import AppKit
import AVFoundation
import CoreMedia
import Foundation

setbuf(stdout, nil)

final class AudioDeliveryCounter {
    private let lock = NSLock()
    private var deliveries = 0
    func record(_ sample: CMSampleBuffer) {
        guard CMSampleBufferDataIsReady(sample), CMSampleBufferGetNumSamples(sample) > 0 else { return }
        lock.lock(); deliveries += 1; lock.unlock()
    }
    var count: Int { lock.lock(); defer { lock.unlock() }; return deliveries }
}

final class MovingAudioFixtureView: NSView {
    var position = 0.0
    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill(); bounds.fill()
        NSColor.systemOrange.setFill()
        NSRect(x: position, y: 100, width: 80, height: 80).fill()
    }
}

func pump(_ seconds: Double) { RunLoop.current.run(until: Date().addingTimeInterval(seconds)) }
func waitFor(_ name: String, timeout: Double = 10, _ condition: () -> Bool) {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition(), Date() < deadline { pump(0.05) }
    precondition(condition(), name)
    print("PASS \(name)")
}

let videoOnly = CommandLine.arguments.dropFirst(2).first == "--video-only"
let audio: AVCaptureDevice?
if videoOnly {
    let videos = AVCaptureDevice.DiscoverySession(deviceTypes: [.external], mediaType: .video, position: .unspecified).devices
    guard !videos.contains(where: { $0.transportType == 0x75736220 }) else {
        print("SKIP no-card roundtrip requires disconnecting USB video inputs"); exit(2)
    }
    audio = nil
} else {
    guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
        print("SKIP microphone authorization unavailable; no prompt or pass"); exit(2)
    }
    let audios = AVCaptureDevice.DiscoverySession(deviceTypes: [.microphone], mediaType: .audio, position: .unspecified).devices
    let requested = ProcessInfo.processInfo.environment["MONIVIEW_TEST_AUDIO_NAME"] ?? "Jemdo"
    audio = audios.first(where: { $0.localizedName.localizedCaseInsensitiveContains(requested) })
    guard audio != nil else { print("SKIP requested external audio device unavailable"); exit(2) }
}
guard CGPreflightScreenCaptureAccess() else {
    print("SKIP screen recording authorization unavailable; no prompt or pass"); exit(2)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 360),
                      styleMask: [.titled], backing: .buffered, defer: false)
window.title = "MoniView window capture validation"
let view = MovingAudioFixtureView(frame: window.contentLayoutRect)
window.contentView = view
window.orderFrontRegardless()
let motion = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { _ in
    view.position = (view.position + 5).truncatingRemainder(dividingBy: 540)
    view.display()
}
// CaptureManager takes a single startup snapshot. AppKit can return from
// orderFrontRegardless() before ScreenCaptureKit lists this new window.
// Wait only for fixture setup, never refresh on behalf of the manager.
func waitForFixturePublication() {
    let id = UInt32(window.windowNumber)
    var published = false
    let registration = Task { @MainActor in
        while !Task.isCancelled {
            let options = try? await MacWindowCapture.availableWindows(excludingBundleID: nil)
            if options?.contains(where: { $0.id == id }) == true {
                published = true
                return
            }
            try? await Task.sleep(nanoseconds: 100_000_000)
        }
    }
    defer { registration.cancel() }
    waitFor("ScreenCaptureKit lists fixture before startup") { published }
}
waitForFixturePublication()

// This binary has its own process-name defaults domain, never dev.moniview.app.
let testDomain = ProcessInfo.processInfo.processName
precondition(Bundle.main.bundleIdentifier != "dev.moniview.app", "Use the independent fixture executable")
UserDefaults.standard.removePersistentDomain(forName: testDomain)
UserDefaults.standard.set(CaptureSourceKind.macWindow.rawValue, forKey: "source.kind")
UserDefaults.standard.set(window.windowNumber, forKey: "source.windowID")
UserDefaults.standard.set(audio?.uniqueID ?? "off", forKey: "audio.selection")
let manager = CaptureManager(supportedInterpolationQualities: [.flowBlend])
let counter = AudioDeliveryCounter()
manager.audioSampleObserverForTesting = { counter.record($0) }
// Mute the preview so the test does not play a game through the user's speakers.
// The recorded track must still receive the actual external-device samples.
manager.setMuted(true)
if let audio {
    waitFor("saved external audio discovered on window-only startup") {
        manager.audioOptions.contains { $0.id == audio.uniqueID } &&
        manager.selectedAudioID == audio.uniqueID && manager.audioStatus == "实时监听中"
    }
    waitFor("window-only session running and delivering audio") {
        manager.session.isRunning && counter.count > 10
    }
}
func selectFixtureWindow() {
    let id = UInt32(window.windowNumber)
    waitFor("test window is available for explicit selection") {
        manager.macWindowOptions.contains { $0.id == id }
    }
    precondition(manager.selectedMacWindowID == nil, "Never restore a stale window ID")
    manager.selectedMacWindowID = id
}
selectFixtureWindow()
waitFor("window frames arrive through CaptureManager") {
    manager.frames.latest() != nil && manager.isRunning
}
let output = URL(fileURLWithPath: CommandLine.arguments[1])
manager.startRecording(to: output)
waitFor("window recording began") { manager.isRecording }
let selectedWindow = manager.selectedMacWindowID
let windowStartsBeforeRefresh = manager.windowCaptureStartCountForTesting
manager.refreshMacWindows()
pump(2.5)
precondition(manager.selectedMacWindowID == selectedWindow, "refresh must preserve the recorded window")
precondition(manager.windowCaptureStartCountForTesting == windowStartsBeforeRefresh,
             "refresh during recording must not restart the ScreenCaptureKit stream")
manager.stopRecording()
waitFor("window recording finalized", timeout: 15) { !manager.isRecording }
precondition(manager.recordingError == nil, manager.recordingError ?? "recording error")
precondition(FileManager.default.fileExists(atPath: output.path), "recording missing")
if videoOnly {
    manager.sourceKind = .device
    pump(0.5)
    precondition(manager.selectedVideoID == nil && manager.session.inputs.isEmpty, "No camera fallback")
    precondition(manager.selectedMacWindowID == nil && manager.macWindowOptions.isEmpty, "Clear stale window choices")
    manager.sourceKind = .macWindow
    selectFixtureWindow()
    waitFor("explicitly reselected window resumes") { manager.isRunning && manager.frames.latest() != nil }
    // Invalidate device setup before its completion can return to the main queue.
    manager.sourceKind = .device
    manager.sourceKind = .macWindow
    selectFixtureWindow()
    waitFor("rapid source roundtrip restores window frames") { manager.isRunning && manager.frames.latest() != nil }
    let retryURL = output.deletingLastPathComponent().appendingPathComponent("after-switch.mov")
    manager.startRecording(to: retryURL)
    waitFor("recording starts after rapid source roundtrip") { manager.isRecording }
    pump(0.6)
    manager.stopRecording()
    waitFor("second window recording finalized", timeout: 15) { !manager.isRecording }
    precondition(manager.recordingError == nil && FileManager.default.fileExists(atPath: retryURL.path))
    manager.selectedMacWindowID = nil
    pump(0.3)
    precondition(!manager.isRunning && manager.frames.latest() == nil, "Deselecting stops the window")
    motion.invalidate()
    window.orderOut(nil)
    UserDefaults.standard.removePersistentDomain(forName: testDomain)
    print("PASS no-card roundtrip without camera fallback or audio input")
    exit(0)
}

guard let externalAudio = audio else { fatalError("Missing external audio fixture") }
print("PASS recording finalized with external audio while preview muted")

if AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
    let videos = AVCaptureDevice.DiscoverySession(deviceTypes: [.external, .builtInWideAngleCamera], mediaType: .video, position: .unspecified).devices
    if let video = videos.first(where: { $0.localizedName.localizedCaseInsensitiveContains("Jemdo") }) {
        UserDefaults.standard.set(video.uniqueID, forKey: "device.lastVideo")
        manager.sourceKind = .device
        waitFor("switch to capture device preserves external audio") {
            !manager.formatOptions.isEmpty && manager.session.inputs.count == 2 && manager.audioStatus == "实时监听中"
        }
        let before = counter.count
        manager.sourceKind = .macWindow
        selectFixtureWindow()
        waitFor("switch back to window preserves external audio deliveries") {
            manager.session.inputs.count == 1 && manager.session.isRunning && counter.count > before + 10
        }
    } else { print("SKIP video-device roundtrip: Jemdo video unavailable") }
} else { print("SKIP video-device roundtrip: camera authorization unavailable") }

manager.selectAudioDevice(id: "invalid-fixture-device-id")
waitFor("failed audio selection restores running external input") {
    manager.selectedAudioID == externalAudio.uniqueID && manager.session.isRunning && manager.statusMessage != nil
}
manager.selectAudioDevice(id: nil)
waitFor("audio off stops the empty capture session") {
    manager.session.inputs.isEmpty && !manager.session.isRunning && manager.audioStatus == "未连接音频"
}
pump(0.3)
let stopped = counter.count
pump(0.5)
precondition(counter.count == stopped, "audio continued while off")
let videoSequence = manager.frames.latest()?.1 ?? 0
pump(0.5)
precondition((manager.frames.latest()?.1 ?? 0) > videoSequence, "audio off stopped the window video stream")
manager.selectAudioDevice(id: externalAudio.uniqueID)
waitFor("audio re-enable restarts delivery without changing the window") {
    manager.session.isRunning && counter.count > stopped + 10
}
manager.selectAudioDevice(id: nil)
waitFor("fixture audio teardown") { !manager.session.isRunning }
motion.invalidate()
window.orderOut(nil)
UserDefaults.standard.removePersistentDomain(forName: testDomain)
print("PASS real window-source audio lifecycle; delivery, mute independence and source roundtrip. File tracks are checked by the script.")
