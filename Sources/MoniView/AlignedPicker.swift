import AppKit
import SwiftUI

struct PickerChoice<Value: Hashable> {
    let value: Value
    let title: String
}

/// A native pop-up control accepts the row's proposed width instead of hugging its title.
struct AlignedPicker<Value: Hashable>: NSViewRepresentable {
    let title: String
    let choices: [PickerChoice<Value>]
    @Binding var selection: Value
    @Environment(\.isEnabled) private var isEnabled

    func makeCoordinator() -> PickerCoordinator { PickerCoordinator() }
    func makeNSView(context: Context) -> NSPopUpButton {
        let view = NSPopUpButton(frame: .zero, pullsDown: false)
        view.font = .systemFont(ofSize: 11)
        view.target = context.coordinator
        view.action = #selector(PickerCoordinator.changed(_:))
        view.menu?.delegate = context.coordinator
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        return view
    }
    func updateNSView(_ view: NSPopUpButton, context: Context) {
        context.coordinator.update(view, choices: choices, selection: $selection, enabled: isEnabled)
        view.setAccessibilityLabel(L10n.text(title))
    }
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSPopUpButton, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 195, height: 27)
    }
}

@MainActor
final class PickerCoordinator: NSObject, NSMenuDelegate {
    private var isTracking = false
    private var displayedValues: [AnyHashable] = []
    private var refresh: (() -> Void)?
    private var select: ((AnyHashable) -> Void)?

    func update<Value>(_ view: NSPopUpButton, choices: [PickerChoice<Value>],
                       selection: Binding<Value>, enabled: Bool) {
        // During menu tracking the index belongs to the displayed list, even if
        // discovery refreshes, reorders or removes sources in the background.
        select = { value in
            guard enabled, let choice = choices.first(where: { AnyHashable($0.value) == value }) else { return }
            selection.wrappedValue = choice.value
        }
        refresh = { [weak self, weak view] in
            guard let self, let view, !self.isTracking else { return }
            self.displayedValues = choices.map { AnyHashable($0.value) }
            let titles = choices.map(\.title)
            if view.itemTitles != titles {
                view.removeAllItems()
                // addItems(withTitles:) coalesces equal names on some macOS versions.
                for title in titles {
                    view.menu?.addItem(NSMenuItem(title: title, action: nil, keyEquivalent: ""))
                }
            }
            let index = choices.firstIndex(where: { $0.value == selection.wrappedValue }) ?? -1
            if view.indexOfSelectedItem != index { view.selectItem(at: index) }
            view.isEnabled = enabled && !choices.isEmpty
            view.toolTip = view.titleOfSelectedItem
        }
        if !isTracking { refresh?() }
    }

    func menuWillOpen(_ menu: NSMenu) { isTracking = true }
    func menuDidClose(_ menu: NSMenu) {
        // AppKit can deliver the action after menuDidClose. Keep its index valid
        // through that delivery and also reconcile a cancelled menu.
        DispatchQueue.main.async { [weak self] in
            self?.isTracking = false
            self?.refresh?()
        }
    }
    @objc func changed(_ sender: NSPopUpButton) {
        let index = sender.indexOfSelectedItem
        guard displayedValues.indices.contains(index) else { return }
        select?(displayedValues[index])
    }
}
