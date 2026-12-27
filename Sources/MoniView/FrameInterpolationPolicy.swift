import Foundation

enum FrameInterpolationMode: String, CaseIterable, Identifiable, Codable {
    case off = "关闭"
    case efficient = "流畅 · 720p"
    case balanced = "均衡 · 720p"
    case quality = "清晰 · 1080p"
    case flowBlend = "光流 · Beta"

    var id: String { rawValue }
    // Preserve the persisted raw value from early development builds.
    var title: String {
        switch self {
        case .off: return rawValue
        case .efficient: return "低 · 自适应"
        case .balanced: return "中 · 最高720p"
        case .quality: return "高 · 最高1080p"
        case .flowBlend: return "光流 Beta · 最高1080p"
        }
    }
    var longEdgeCap: Int? {
        switch self {
        case .off: return nil
        case .efficient, .balanced: return 1280
        case .quality: return 1920
        case .flowBlend: return 1920
        }
    }

    static func availableQuality(_ requested: FrameInterpolationMode,
                                 supported: [FrameInterpolationMode]) -> FrameInterpolationMode {
        if requested != .off && supported.contains(requested) { return requested }
        return [.flowBlend, .balanced, .efficient, .quality].first(where: supported.contains) ?? .off
    }
}

/// Pure admission and input sizing policy. The renderer owns displayLink, buffers and its
/// ONE shared GPU semaphore. No queue, timer, platform capability inference or fake frames.
enum FrameInterpolationPolicy {
    static let defaultEnabled = false
    static let phase = 0.5
    /// Temporal multipliers the engine can generate. Each step adds one midpoint between
    /// the same pair of source frames, so 3x fills a 20 FPS source up to 60.
    static let maxMultiplier = 3.0

    /// Temporal multiplier that lifts contentFPS to the smoothness target without asking
    /// the display for more than it refreshes. The smallest multiplier that reaches the
    /// target wins, so 30 FPS content keeps its existing 2x path and only slower content
    /// pays for a third slot.
    /// Below this the third phase is worth its cost. Two ceilings meet here and the display
    /// one binds first: three presentations of 25 FPS content need 75 Hz, so on a 60 Hz panel
    /// the check above rejects 3x for everything at or above 20.17 FPS before this threshold
    /// is ever consulted, and content at 25 to 29.97 FPS doubles to 50 to 59.94 instead. The
    /// threshold therefore never changes a result below 74.5 Hz, the lowest refresh rate that
    /// can hold three presentations of 25 FPS content. It is set here rather than at the
    /// doubling boundary because the estimate is not reliable enough to justify a heavier
    /// pipeline whose per-pair timing changes whenever the number moves; below it the shortfall
    /// is large enough that only the third phase reaches the target.
    static let lowRateThreshold = 25.0

    static func multiplier(contentFPS: Double, targetFPS: Double, displayFPS: Double) -> Double {
        guard contentFPS.isFinite, contentFPS > 0, displayFPS.isFinite, displayFPS > 0 else { return 1 }
        let target = min(targetFPS.isFinite && targetFPS > 0 ? targetFPS : 60, displayFPS)
        // Decide by whether doubling reaches the target, not by which exact rate was
        // measured: the estimate moves between neighbouring values run to run, and a
        // decision that flips with it changes the pipeline's timing every time.
        let doublingReaches = contentFPS * 2 >= target - 0.5 && contentFPS * 2 <= displayFPS + 0.5
        if doublingReaches { return 2 }
        let tripleReaches = contentFPS * 3 >= target - 0.5 && contentFPS * 3 <= displayFPS + 0.5
        if tripleReaches, contentFPS < lowRateThreshold { return 3 }
        // Nothing reaches the target: take whatever fits so the picture still improves,
        // but never the heavier path on an estimate this uncertain.
        if contentFPS * 2 <= displayFPS + 0.5 { return 2 }
        return 1
    }

    /// Phases of the generated midpoints for one pair, in presentation order. 2x yields
    /// [0.5]; 3x yields [1/3, 2/3].
    static func midpointPhases(multiplier: Double) -> [Float] {
        guard multiplier.isFinite, multiplier >= 2, multiplier <= maxMultiplier else { return [] }
        let steps = Int(multiplier.rounded())
        guard steps >= 2, abs(multiplier - Double(steps)) < 0.001 else { return [] }
        return (1..<steps).map { Float($0) / Float(steps) }
    }

    /// Presentations the display can hold inside one pair period, capped at the engine's own
    /// stated multiplier. The step is chosen from a tolerant cadence estimate while the period
    /// comes from measured PTS, so the two can disagree: the same 60 FPS pair holds two
    /// presentations on a 120 Hz panel, one on a 60 Hz panel, and a cadence that reads it as
    /// 20 FPS content asks for three on both. Asking for more than the display can hold pushes
    /// the endpoint past its deadline, so the step is reduced to what this pair actually fits.
    static func multiplierFittingPair(_ multiplier: Double, pairPeriod: Double, displayFPS: Double) -> Double {
        guard multiplier.isFinite, multiplier >= 1, pairPeriod.isFinite, pairPeriod > 0,
              displayFPS.isFinite, displayFPS > 0 else { return 1 }
        let stated = max(1, Int(multiplier.rounded()))
        guard stated >= 2 else { return 1 }
        // Tolerance absorbs the float error in 60 * (1/60) and the sub-percent difference
        // between a 59.94 pair and a 60 Hz slot grid; a genuinely missing slot is 0.5 or
        // more away, so a 2% allowance cannot hide one.
        let capacity = displayFPS * pairPeriod + 0.02
        var allowed = 1
        for step in 2...min(stated, 3) where Double(step) <= capacity { allowed = step }
        return Double(allowed)
    }

    /// Follow normally pairs against the last rendered unique endpoint. Prefer the raw
    /// adjacent capture pair only when fresh input-side evidence says the content cadence
    /// is effectively the capture cadence and strict pixel equality confirms a change.
    /// A missing/stale estimate never blocks the existing unique-pair path.
    static func prefersAdjacentInputPair(inputFPS: Double?, signalFPS: Double,
                                         evidenceFreshForCurrentEpoch: Bool,
                                         adjacentFramesAreDifferent: Bool) -> Bool {
        guard evidenceFreshForCurrentEpoch, adjacentFramesAreDifferent,
              let inputFPS, inputFPS.isFinite, inputFPS > 0,
              signalFPS.isFinite, signalFPS > 0 else { return false }
        return abs(inputFPS - signalFPS) <= max(1.5, signalFPS * 0.05)
    }
    static let budgetFraction = 0.9
    static let pairBudgetFraction = 0.9
    static let midpointBudgetFraction = 1.5
    static let overloadCooldownSeconds = 2.0

    /// FrameProcessor work/queue waits can outlive the command's GPU timestamp span.
    /// Use encode start through completion callback, including command/queue waits.
    /// This excludes drawable acquisition, actual presentation, main-thread completion
    /// bookkeeping and capture transport; it is not total renderer slot occupancy.
    static func processingCost(cpu: Double, gpu: Double, encodeToCompletion: Double) -> Double {
        guard cpu.isFinite, gpu.isFinite, encodeToCompletion.isFinite,
              cpu >= 0, gpu >= 0, encodeToCompletion >= 0 else { return .infinity }
        return max(cpu + gpu, encodeToCompletion)
    }

    /// Inference may span more than one display slot when encoded ahead of its
    /// presentation. Bound that lead AND the whole pair; the cheap endpoint still
    /// needs to fit its own slot. Deadline checks in the renderer remain mandatory.
    static func costsFit(midpoint: Double, source: Double, slot: Double) -> Bool {
        costsFit(midpoints: [midpoint], source: source, slot: slot)
    }

    /// A 3x pair spends two midpoint commands plus the endpoint inside the same period, so
    /// the whole period has to carry all of them rather than one midpoint and one endpoint.
    static func costsFit(midpoints: [Double], source: Double, slot: Double) -> Bool {
        guard !midpoints.isEmpty, source.isFinite, slot.isFinite, source >= 0, slot > 0,
              midpoints.allSatisfy({ $0.isFinite && $0 >= 0 }) else { return false }
        guard midpoints.allSatisfy({ $0 <= slot * midpointBudgetFraction }),
              source <= slot * budgetFraction else { return false }
        let generated = midpoints.reduce(0, +)
        return generated + source <= Double(midpoints.count + 1) * slot * pairBudgetFraction
    }

    /// Cost of one pair when its flow phases are encoded together before the first
    /// presentation. That first command already includes every generated phase; only
    /// later cached-phase presentations and the source endpoint add more commands.
    static func pairCost(generationBatch: Double, subsequentPresentation: Double?,
                        sourceEndpoint: Double, generatedPhaseCount: Int) -> Double? {
        guard generatedPhaseCount >= 1, generationBatch.isFinite, generationBatch >= 0,
              sourceEndpoint.isFinite, sourceEndpoint >= 0 else { return nil }
        let subsequentCount = generatedPhaseCount - 1
        if subsequentCount > 0 {
            guard let subsequentPresentation, subsequentPresentation.isFinite,
                  subsequentPresentation >= 0 else { return nil }
            let total = generationBatch + subsequentPresentation * Double(subsequentCount) + sourceEndpoint
            return total.isFinite ? total : nil
        }
        let total = generationBatch + sourceEndpoint
        return total.isFinite ? total : nil
    }

    /// Check measured work against its actual phase intervals and the whole source-pair
    /// period. `generationBatch` is counted once even when that command generated 2 phases.
    static func costsFit(generationBatch: Double, subsequentPresentation: Double?,
                        sourceEndpoint: Double, phases: [Double], pairPeriod: Double) -> Bool {
        guard !phases.isEmpty, phases.allSatisfy({ $0.isFinite && $0 > 0 && $0 < 1 }),
              zip(phases, phases.dropFirst()).allSatisfy({ pair in pair.0 < pair.1 }),
              pairPeriod.isFinite, pairPeriod > 0,
              let total = pairCost(generationBatch: generationBatch,
                                   subsequentPresentation: subsequentPresentation,
                                   sourceEndpoint: sourceEndpoint,
                                   generatedPhaseCount: phases.count) else { return false }

        let generationSlot = phases[0] * pairPeriod
        guard generationBatch <= generationSlot * midpointBudgetFraction else { return false }
        if phases.count > 1 {
            guard let subsequentPresentation else { return false }
            for (previous, next) in zip(phases, phases.dropFirst()) {
                guard subsequentPresentation <= (next - previous) * pairPeriod * budgetFraction else { return false }
            }
        }
        let endpointSlot = (1 - phases[phases.count - 1]) * pairPeriod
        guard sourceEndpoint <= endpointSlot * budgetFraction else { return false }
        return total <= pairPeriod * pairBudgetFraction
    }

    /// Force ignores measured budget only. A finite measurement and a feasible
    /// presentation deadline are still required; display/input eligibility is separate.
    static func allowsMeasuredPair(midpoint: Double, source: Double, slot: Double, force: Bool, deadlineFits: Bool) -> Bool {
        allowsMeasuredPair(midpoints: [midpoint], source: source, slot: slot, force: force, deadlineFits: deadlineFits)
    }

    /// Multi-phase variant: force still bypasses the budget, but a real GPU failure or a
    /// missed deadline is never overridden, and every midpoint in the period is counted.
    static func allowsMeasuredPair(midpoints: [Double], source: Double, slot: Double, force: Bool, deadlineFits: Bool) -> Bool {
        guard deadlineFits, !midpoints.isEmpty, source.isFinite, slot.isFinite,
              source >= 0, slot > 0,
              midpoints.allSatisfy({ $0.isFinite && $0 >= 0 }) else { return false }
        return force || costsFit(midpoints: midpoints, source: source, slot: slot)
    }

    /// Batch-aware renderer admission. Force bypasses only the measured budget; phase
    /// ordering, finite costs and the actual presentation deadline still apply.
    static func allowsMeasuredPair(generationBatch: Double, subsequentPresentation: Double?,
                                   sourceEndpoint: Double, phases: [Double], pairPeriod: Double,
                                   force: Bool, deadlineFits: Bool) -> Bool {
        guard deadlineFits, !phases.isEmpty,
              phases.allSatisfy({ $0.isFinite && $0 > 0 && $0 < 1 }),
              zip(phases, phases.dropFirst()).allSatisfy({ pair in pair.0 < pair.1 }),
              generationBatch.isFinite, generationBatch >= 0,
              sourceEndpoint.isFinite, sourceEndpoint >= 0,
              pairPeriod.isFinite, pairPeriod > 0,
              phases.count == 1 || (subsequentPresentation?.isFinite == true && (subsequentPresentation ?? -1) >= 0) else { return false }
        return force || costsFit(generationBatch: generationBatch,
            subsequentPresentation: subsequentPresentation, sourceEndpoint: sourceEndpoint,
            phases: phases, pairPeriod: pairPeriod)
    }

    /// Force can retry a budget failure immediately, but cannot clear an active
    /// GPU failure cooldown. A real mode/session change has its own reset lifecycle.
    static func preserveFailureCooldown(forceChanged: Bool, modeChanged: Bool, failureActive: Bool, until: Double, now: Double) -> Double {
        guard forceChanged, !modeChanged, failureActive, until.isFinite, now.isFinite, until > now else { return 0 }
        return until
    }

    struct Dimensions: Equatable {
        let width: Int
        let height: Int
    }

    /// Preserve aspect ratio up to <2 pixels of downward even rounding on each axis.
    /// Portrait uses the same long-edge budget. Never upscale a small source.
    static func targetDimensions(width: Int, height: Int, mode: FrameInterpolationMode, inputFPS: Double? = nil, maximumLongEdge: Int? = nil) -> Dimensions? {
        guard width >= 2, height >= 2, var cap = mode.longEdgeCap else { return nil }
        // Higher input cadence halves the useful inference budget. A smaller working
        // frame keeps Smooth inexpensive; runtime measurements still gate admission.
        if mode == .efficient, let fps = inputFPS, fps.isFinite, fps > 40 { cap = min(cap, 960) }
        // Flow-blend analysis is far cheaper per pixel than the ML processor. Above 40 FPS
        // the slot halves, so larger sources step down to the measured 720p rung; a source
        // that already fits the tier ceiling is kept intact, because the Core Image rescale
        // needed to shrink it costs more than the smaller search saves (measured on
        // 1080p: native 0.29 ms vs 1280x720 0.48 ms GPU p95, and the native midpoint is
        // sharper as well).
        if mode == .flowBlend, let fps = inputFPS, fps.isFinite, fps > 40, max(width, height) > 1920 {
            cap = min(cap, 1280)
        }
        if let maximumLongEdge { guard maximumLongEdge >= 2 else { return nil }; cap = min(cap, maximumLongEdge) }
        let scale = min(1, Double(cap) / Double(max(width, height)))
        let targetWidth = Int((Double(width) * scale / 2).rounded(.down)) * 2
        let targetHeight = Int((Double(height) * scale / 2).rounded(.down)) * 2
        guard targetWidth >= 2, targetHeight >= 2 else { return nil }
        return Dimensions(width: targetWidth, height: targetHeight)
    }

    static func reducedLongEdge(after current: Int) -> Int? {
        // Below 854px, enlarged midpoints visibly pulse between soft and sharp.
        [1280, 960, 854].first { $0 < current }
    }

    /// Next higher working-size rung after a step-down; nil means the mode ceiling.
    static func raisedLongEdge(after current: Int) -> Int? {
        [640, 854, 960, 1280].first { $0 > current }
    }

    /// Effective long-edge ceiling for a mode at a given input cadence. Mirrors the
    /// >40 FPS efficient-tier cap in targetDimensions so callers can compare rungs.
    static func ceilingLongEdge(mode: FrameInterpolationMode, inputFPS: Double?) -> Int? {
        guard var cap = mode.longEdgeCap else { return nil }
        if mode == .efficient, let fps = inputFPS, fps.isFinite, fps > 40 { cap = min(cap, 960) }
        if mode == .flowBlend, let fps = inputFPS, fps.isFinite, fps > 40 { cap = min(cap, 1280) }
        return cap
    }

    /// Validate the delivered sampling rate independently of the content-rate range below.
    /// ScreenCaptureKit window capture commonly samples at 120 Hz while its content updates
    /// at 20 FPS. This value must never be passed to `nominalInputFPS` as if it were content.
    static func samplingFPS(_ measuredFPS: Double) -> Double? {
        guard measuredFPS.isFinite, measuredFPS >= 10, measuredFPS <= 240 else { return nil }
        return measuredFPS
    }

    /// Preserve fractional broadcast content rates; normalize only the small UVC overshoot
    /// around nominal 60. Callers should prefer configured content rate / precise PTS cadence
    /// over integer FPS counters, and use the result consistently for slot timing.
    static func nominalInputFPS(_ inputFPS: Double) -> Double? {
        // A one-second unique-content window can land just under a nominal 20 FPS source.
        // Admit that measurement noise without opening the door to 10/15 FPS content.
        guard inputFPS.isFinite, inputFPS >= 19.5, inputFPS <= 60.25 else { return nil }
        return min(inputFPS, 60)
    }

    /// Content admission for a real pair. Unique-pair timing supplies the measured content
    /// period; capture-adjacent timing supplies only the sampling signal. This guard prevents
    /// a high sampling rate from becoming an invented high-rate content request.
    static func admittedPairContentFPS(pairPeriod: Double, samplingFPS: Double,
                                       usesUniquePairTiming: Bool,
                                       measuredContentFPS: Double? = nil) -> Double? {
        guard pairPeriod.isFinite, pairPeriod > 0,
              let sampling = Self.samplingFPS(samplingFPS) else { return nil }
        let measured = usesUniquePairTiming
            ? (measuredContentFPS ?? 1 / pairPeriod) : sampling
        return nominalInputFPS(measured)
    }

    /// inputValid includes stable measured cadence, valid increasing PTS and no stream
    /// discontinuity. The 0.5 Hz tolerance admits nominal clock differences only; actual
    /// missed presentation slots must still fall back, never count duplicated frames.
    static func eligibility(runtimeSupported: Bool, inputFPS: Double,
                            displayFPS: Double, inputValid: Bool,
                            multiplier: Double = 2) -> Bool {
        guard runtimeSupported, inputValid, let nominal = nominalInputFPS(inputFPS),
              displayFPS.isFinite, displayFPS > 0,
              multiplier.isFinite, multiplier >= 1, multiplier <= maxMultiplier else { return false }
        return multiplier * nominal <= displayFPS + 0.5
    }

}

/// Renderer-local rolling costs. Only a new observation changes the percentiles.
/// Reuse both arrays and keep reads independent of sample count.
struct InterpolationCostWindow {
    private static let capacity = 32
    private var samples: [Double] = []
    private var ordered: [Double] = []
    private var next = 0

    var steady: Bool { samples.count >= 16 }
    var p95: Double? {
        guard !ordered.isEmpty else { return nil }
        return ordered[Int(Double(ordered.count) * 0.95)]
    }
    var admission: Double? {
        guard ordered.count >= 6 else { return nil }
        return steady ? p95 : ordered[ordered.count / 2]
    }
    var estimate: Double? { admission ?? p95 }

    mutating func append(_ cost: Double) {
        if samples.count == Self.capacity {
            samples[next] = cost
            next = (next + 1) % Self.capacity
        } else {
            samples.append(cost)
        }
        ordered.removeAll(keepingCapacity: true)
        ordered.append(contentsOf: samples)
        ordered.sort()
    }

    mutating func removeAll() {
        samples.removeAll(keepingCapacity: true)
        ordered.removeAll(keepingCapacity: true)
        next = 0
    }
}
