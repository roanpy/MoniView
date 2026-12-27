import AppKit
import SwiftUI

@main
@MainActor
struct PreviewControlsTests {
    static var checks = 0
    static func check(_ condition: Bool, _ reason: String) {
        precondition(condition, reason)
        checks += 1
    }

    static func main() {
        var controls = PreviewControls()
        check(!controls.dismiss(), "No overlay consumes Escape")
        controls.showsInfo = true
        controls.toggle(.settings)
        controls.toggle(.clarity)
        controls.toggle(.settings)
        check(controls.panel == .settings && controls.showsInfo, "Rapid switching preserves Info")
        check(controls.dismiss() && controls.panel == nil && controls.showsInfo, "Close panel first")
        check(controls.dismiss() && !controls.showsInfo && !controls.dismiss(), "Then close Info")
        controls.toggle(.color)
        controls.toggle(.color)
        check(controls.panel == nil, "Same control toggles closed")

        for state in ["强制插帧运行中", "插帧运行中", "关闭", "插帧准备中", "重复画面 · 跳过插帧"] {
            let stopped = MotionReadout(running: false, generated: 22, state: state, followsContent: true, activity: (2, 30))
            check(stopped.target == nil && stopped.status == "等待输入画面", "No signal overrides stale samples")
            let idle = MotionReadout(running: true, generated: 0, state: state, followsContent: true, activity: (2, 30))
            check(idle.target == nil && idle.status == (state.hasPrefix("重复") ? state : "本次采样未生成新帧"),
                  "No target or running claim without presentations")
        }
        let unknown = MotionReadout(running: true, generated: 25, state: "插帧准备中", followsContent: true, activity: nil)
        check(unknown.status == "插帧运行中" && unknown.target == nil, "No inferred multiplier")
        for (follow, multiplier, basis, target) in [(false, 2.0, 60.0, 120), (true, 2, 30, 60), (true, 3, 20, 60)] {
            let text = MotionReadout(running: true, generated: 25, state: "", followsContent: follow,
                                     activity: (multiplier, basis)).target ?? ""
            check(text.hasPrefix(follow ? "内容配对" : "采集") && text.hasSuffix("目标 \(target)") &&
                  text.contains("\(Int(multiplier))×"), "Pair basis and target")
        }

        // AppKit fixture with no capture, permission prompts or saved preferences.
        _ = NSApplication.shared
        let view = NSPopUpButton(frame: .zero, pullsDown: false)
        let delegate = PickerCoordinator()
        let menu = view.menu!
        var id: Int? = nil
        let selection = Binding<Int?>(get: { id }, set: { id = $0 })
        func refresh(_ values: [Int?], enabled: Bool = true) {
            delegate.update(view, choices: values.map { PickerChoice(value: $0, title: $0 == nil ? "Choose" : "Same") },
                            selection: selection, enabled: enabled)
        }
        refresh([nil, 11, 22])
        check(view.numberOfItems == 3 && view.indexOfSelectedItem == 0, "Duplicate titles keep both IDs")
        delegate.menuWillOpen(menu)
        refresh([nil, 22, 11])
        view.selectItem(at: 1)
        delegate.menuDidClose(menu)
        delegate.changed(view)
        check(id == 11, "Reordering while tracking selects the displayed ID")
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        check(view.indexOfSelectedItem == 2, "Reconcile new position after menu closes")
        delegate.menuWillOpen(menu)
        refresh([nil, 33, 11])
        view.selectItem(at: 1)
        delegate.changed(view)
        check(id == 11, "Removed item cannot select replacement at same index")
        delegate.menuDidClose(menu)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.02))
        refresh([nil, 33, 11], enabled: false)
        view.selectItem(at: 1)
        delegate.changed(view)
        check(!view.isEnabled && id == 11, "Disabled menu cannot change source")
        refresh([nil, 33])
        check(view.indexOfSelectedItem == -1, "Missing source never picks another")
        view.selectItem(at: 0)
        delegate.changed(view)
        check(id == nil, "Explicitly clearing a selection works")
        print("Preview controls PASS: \(checks) checks")
    }
}
