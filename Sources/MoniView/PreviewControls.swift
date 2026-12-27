import Foundation

/// The information card can stay open beside a single editing panel.
enum PanelKind: String, Hashable {
    case clarity, color, settings, access
}

struct PreviewControls {
    var panel: PanelKind?
    var showsInfo = false

    mutating func toggle(_ kind: PanelKind) {
        panel = (panel == kind || (panel == .access && kind == .settings)) ? nil : kind
    }

    /// Return false only when the window should handle Escape itself.
    mutating func dismiss() -> Bool {
        if panel == .access { panel = .settings }
        else if panel != nil { panel = nil }
        else if showsInfo { showsInfo = false }
        else { return false }
        return true
    }
}

/// Keep sampled presentations separate from recent pair metadata. A pair can
/// outlive the last generated presentation, especially when the input stops.
struct MotionReadout {
    let status: String
    let target: String?

    init(running: Bool, generated: Int, state: String, followsContent: Bool,
         activity: (multiplier: Double, basisFPS: Double)?) {
        guard running else {
            status = L10n.text("等待输入画面")
            target = nil
            return
        }
        guard generated > 0 else {
            switch state {
            case "关闭", "插帧准备中", "插帧运行中", "强制插帧运行中", "":
                status = L10n.text("本次采样未生成新帧")
            default:
                status = L10n.text(state)
            }
            target = nil
            return
        }
        status = L10n.text("插帧运行中")
        if let activity {
            let fps = activity.basisFPS
            target = L10n.format(followsContent ? "内容配对 %d FPS · %@ 目标 %d" : "采集 %d FPS · %@ 目标 %d",
                                 Int(fps.rounded()), String(format: "%.0f×", activity.multiplier),
                                 Int((fps * activity.multiplier).rounded()))
        } else {
            target = nil
        }
    }
}

/// Only offer a change when a stable distinct cadence is well below the sampling rate.
enum GameMotionHint {
    static func shouldSuggestFollow(follow: Bool, measured: Int, content: Double?) -> Bool {
        guard !follow, measured > 0, let content, content.isFinite, content >= 18 else { return false }
        let ratio = Double(measured) / content
        return (1.92...2.08).contains(ratio) || (2.88...3.12).contains(ratio)
    }
}
