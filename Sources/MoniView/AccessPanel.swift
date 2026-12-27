import SwiftUI

struct AccessPanel: View {
    @EnvironmentObject private var capture: CaptureManager
    @ObservedObject private var folder = SaveFolder.shared
    @State private var states = [PrivacyPane: AccessState]()
    @State private var targeted = false
    private let accent = Color.orange

    private func refresh() {
        states = Dictionary(uniqueKeysWithValues: PrivacyPane.allCases.map { ($0, $0.status()) })
    }

    private func required(_ pane: PrivacyPane) -> Bool {
        switch pane {
        case .camera: return capture.sourceKind == .device && capture.selectedVideoID != nil
        case .microphone: return capture.selectedAudioID != nil
        case .screen: return capture.sourceKind == .macWindow
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("系统权限").font(.headline)
                Spacer()
                Button("重新检查", action: refresh).buttonStyle(.link)
            }
            VStack(spacing: 10) {
                ForEach(PrivacyPane.allCases, id: \.self) { pane in
                    if pane != .camera { Divider() }
                    let status = states[pane] ?? .unconfirmed
                    let needed = required(pane)
                    HStack(spacing: 9) {
                        Image(systemName: status == .allowed ? "checkmark.circle.fill" :
                                (needed ? "exclamationmark.circle.fill" : "minus.circle"))
                            .foregroundStyle(status == .allowed ? Color.mint : (needed ? accent : .secondary))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(pane.title + " · " + status.title).fontWeight(.semibold)
                            Text(L10n.text(needed ? "当前需要" : "可选") + " · " + pane.purpose)
                                .font(.caption).foregroundStyle(.secondary)
                        }.fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Button("设置") { pane.open() }
                            .accessibilityLabel(L10n.text("打开系统设置") + " · " + pane.title)
                    }
                }
            }
            .padding(12).background(.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
            Text("首次使用时，选择对应的输入或窗口以请求权限。系统设置更改后返回自动检查，必要时重启应用。")
                .font(.caption).foregroundStyle(.secondary)
            if let bundle = appBundle {
                HStack(spacing: 10) {
                    Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 36, height: 36)
                        .onDrag { NSItemProvider(object: bundle as NSURL) }
                    VStack(alignment: .leading, spacing: 4) {
                        Button("在访达中显示当前应用") {
                            NSWorkspace.shared.activateFileViewerSelecting([bundle])
                        }.buttonStyle(.link)
                        Text("录屏列表可用「＋」添加，也可尝试将左侧图标拖入列表。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Divider()
            HStack {
                Text("录制与截图目录").font(.system(size: 12, weight: .semibold)).layoutPriority(1)
                Spacer()
                Button("选择文件夹…") { folder.choose() }.disabled(folder.checking)
            }
            if let url = folder.url {
                HStack {
                    Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle).help(url.path)
                    Spacer()
                    Button("复测") { folder.check(url) }.buttonStyle(.link)
                    Button("清除") { folder.clear() }.buttonStyle(.link)
                }
            }
            VStack(spacing: 5) {
                Label(folderLabel, systemImage: "folder").fontWeight(.medium)
                    .lineLimit(2).truncationMode(.middle)
                Text("拖入文件夹或点选检查。会创建并删除空文件，仅用作本次运行的保存起点。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center)
            .padding(12).frame(maxWidth: .infinity)
            .background(targeted ? accent.opacity(0.12) : .black.opacity(0.18), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(targeted ? accent : .white.opacity(0.2),
                                                             style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
            .dropDestination(for: URL.self) { urls, _ in
                guard urls.count == 1, let url = urls.first, url.isFileURL, !folder.checking else { return false }
                folder.check(url)
                return true
            } isTargeted: { targeted = $0 }
        }
        .font(.system(size: 12)).tint(accent)
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in refresh() }
    }

    private var appBundle: URL? {
        let url = Bundle.main.bundleURL
        return url.isFileURL && url.pathExtension == "app" ? url : nil
    }

    private var folderLabel: String {
        if folder.checking { return L10n.text("正在检查…") }
        switch folder.result {
        case .writable: return L10n.text("可写")
        case .inaccessible: return L10n.text("无法写入，请重新选择")
        case .invalid: return L10n.text("请选择普通文件夹")
        case .cleanup: return L10n.text("无法删除检查文件，请检查目录权限")
        case nil: return L10n.text("每次保存时选择")
        }
    }
}
