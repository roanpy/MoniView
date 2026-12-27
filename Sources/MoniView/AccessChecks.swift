import AppKit
import AVFoundation
import SwiftUI

enum PrivacyPane: String, CaseIterable {
    case camera = "Privacy_Camera"
    case microphone = "Privacy_Microphone"
    case screen = "Privacy_ScreenCapture"

    var title: String {
        switch self {
        case .camera: return L10n.text("摄像头")
        case .microphone: return L10n.text("麦克风")
        case .screen: return L10n.text("屏幕录制")
        }
    }

    var purpose: String {
        switch self {
        case .camera: return L10n.text("视频采集卡与摄像头")
        case .microphone: return L10n.text("监听与录制所选音频")
        case .screen: return L10n.text("仅用于 Mac 窗口采集")
        }
    }

    func status() -> AccessState {
        if self == .screen { return CGPreflightScreenCaptureAccess() ? .allowed : .unconfirmed }
        return AccessState(AVCaptureDevice.authorizationStatus(for: self == .camera ? .video : .audio))
    }

    @MainActor func open() {
        for host in ["com.apple.preference.security", "com.apple.settings.PrivacySecurity.extension"] {
            if let url = URL(string: "x-apple.systempreferences:" + host + "?" + rawValue),
               NSWorkspace.shared.open(url) { return }
        }
        if let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.systempreferences") {
            NSWorkspace.shared.open(app)
        }
    }
}

enum AccessState {
    case allowed, unrequested, blocked, restricted, unconfirmed

    init(_ status: AVAuthorizationStatus) {
        switch status {
        case .authorized: self = .allowed
        case .notDetermined: self = .unrequested
        case .denied: self = .blocked
        case .restricted: self = .restricted
        @unknown default: self = .unconfirmed
        }
    }

    var title: String {
        switch self {
        case .allowed: return L10n.text("已允许")
        case .unrequested: return L10n.text("尚未请求")
        case .blocked: return L10n.text("已拒绝")
        case .restricted: return L10n.text("系统限制")
        case .unconfirmed: return L10n.text("未确认")
        }
    }
}

/// Only probe a directory explicitly supplied by the user. No directory listing,
/// persistent bookmarks, file replacement or background filesystem polling.
enum FolderCheck: Equatable {
    case writable, invalid, inaccessible, cleanup
    static func probe(_ folder: URL) -> FolderCheck {
        guard folder.isFileURL else { return .invalid }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        guard let info = try? folder.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]) else { return .inaccessible }
        guard info.isDirectory == true, info.isPackage == false else { return .invalid }
        let test = folder.appendingPathComponent(".moniview-check-" + UUID().uuidString)
        return test.withUnsafeFileSystemRepresentation { path in
            guard let path else { return .invalid }
            let fd = open(path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o600)
            guard fd >= 0 else { return .inaccessible }
            let closed = close(fd) == 0
            guard unlink(path) == 0 else { return .cleanup }
            return closed ? .writable : .inaccessible
        }
    }
}

@MainActor
final class SaveFolder: ObservableObject {
    static let shared = SaveFolder()
    @Published private(set) var url: URL?
    @Published private(set) var result: FolderCheck?
    @Published private(set) var checking = false

    func check(_ folder: URL) {
        guard !checking else { return }
        checking = true
        result = nil
        url = nil
        Task {
            let outcome = await Task.detached(priority: .userInitiated) { FolderCheck.probe(folder) }.value
            if outcome == .writable { url = folder }
            result = outcome
            checking = false
        }
    }

    func clear() {
        guard !checking else { return }
        url = nil
        result = nil
    }

    func choose() {
        guard let window = NSApp.mainWindow, window.attachedSheet == nil, !checking else { return }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.prompt = L10n.text("检查文件夹")
        panel.beginSheetModal(for: window) { response in
            if response == .OK, let folder = panel.url { self.check(folder) }
        }
    }
}
