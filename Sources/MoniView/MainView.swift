import AppKit
import CoreVideo
import SwiftUI
import UniformTypeIdentifiers

struct MainView: View {
    @EnvironmentObject private var capture: CaptureManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let iconButtonHitTarget: CGFloat = 32
    @State private var controls = PreviewControls()
    @State private var choosingRecordingURL = false
    @State private var expandedInformation = false
    @State private var isFullscreen = false
    @State private var fullscreenControlsVisible = true
    @State private var controlsHideWorkItem: DispatchWorkItem?
    private var edgeToEdgePreview: Bool { isFullscreen || capture.isFittedWindowPreviewActive }

    var body: some View {
        ZStack {
            if edgeToEdgePreview {
                Color.black.ignoresSafeArea()
            } else {
                LinearGradient(
                    colors: [Color(hex: 0x272321), Color(hex: 0x191817), Color(hex: 0x211e1a)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            }

            VStack(spacing: 0) {
                if !edgeToEdgePreview {
                    header
                        .padding(.horizontal, 18)
                        .padding(.top, 9)
                        .padding(.bottom, 7)
                }

                previewArea
                    .padding(.horizontal, edgeToEdgePreview ? 0 : 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .ignoresSafeArea(edges: edgeToEdgePreview ? .all : [])

            quickControls
                .padding(.bottom, isFullscreen ? 26 : 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .opacity(capture.isFittedWindowPreviewActive ? 0 : (!isFullscreen || fullscreenControlsVisible ? 1 : 0))
                .allowsHitTesting(!capture.isFittedWindowPreviewActive && (!isFullscreen || fullscreenControlsVisible))
                .accessibilityHidden(capture.isFittedWindowPreviewActive)
                .animation(.easeInOut(duration: 0.2), value: fullscreenControlsVisible)
        }
        .overlay(alignment: .bottom) {
            GeometryReader { geometry in
                if let panel = controls.panel, !capture.isFittedWindowPreviewActive {
                    let bottom = isFullscreen ? 98.0 : 82.0
                    FloatingControlPanel(panel: panel,
                                         availableHeight: max(120, geometry.size.height - bottom - (isFullscreen ? 12 : 52)),
                                         heading: panelHeader,
                                         content: panelContent)
                    // Transform the card itself, not the full-height overlay container.
                    .transition(reduceMotion ? .opacity : .modifier(
                        active: PanelReveal(opacity: 0, scale: 0.98, offset: 10),
                        identity: PanelReveal(opacity: 1, scale: 1, offset: 0)))
                    .padding(.bottom, bottom)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                }
            }
            .animation(.easeOut(duration: controls.panel == nil ? 0.14 : 0.22),
                       value: controls.panel != nil)
        }
        .background(Color(hex: 0x1d1b19))
        .background {
            WindowFullscreenObserver(isFullscreen: $isFullscreen)
                .frame(width: 1, height: 1)
                .allowsHitTesting(false)
        }
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            if case .active = phase, isFullscreen, controls.panel == nil {
                revealFullscreenControls()
            }
        }
        .animation(.easeInOut(duration: 0.2), value: fullscreenControlsVisible)
        .onChange(of: isFullscreen) { _, enteredFullscreen in
            controlsHideWorkItem?.cancel()
            if enteredFullscreen {
                fullscreenControlsVisible = true
                scheduleFullscreenControlsHide()
            } else {
                fullscreenControlsVisible = true
                NSCursor.setHiddenUntilMouseMoves(false)
            }
        }
        .onChange(of: controls.panel) { _, panel in
            if panel != nil { revealFullscreenControls() }
            else if isFullscreen { scheduleFullscreenControlsHide() }
        }
        .onChange(of: capture.isFittedWindowPreviewActive) { _, active in
            if active { controls = PreviewControls(); controlsHideWorkItem?.cancel() }
        }
        .overlay {
            Button("静音") { capture.setMuted(!capture.isMuted) }
                .keyboardShortcut("m", modifiers: [.command, .shift])
                .hidden().accessibilityHidden(true)
        }
        .onExitCommand {
            if !controls.dismiss(), isFullscreen { NSApp.keyWindow?.toggleFullScreen(nil) }
        }
        .onDisappear {
            controlsHideWorkItem?.cancel()
            NSCursor.setHiddenUntilMouseMoves(false)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: 0xf5a13a), Color(hex: 0xc56a13)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 30, height: 30)
                Image(systemName: "viewfinder")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x201915))
            }

            VStack(alignment: .leading, spacing: 1) {
                Text("MoniView")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: 0xf4eee7))
            }

            Spacer(minLength: 0)
            if capture.isRunning && capture.showsStatusBar && !controls.showsInfo {
                sourceSummary
            }
            Spacer(minLength: 0)

            Button {
                NSApp.keyWindow?.toggleFullScreen(nil)
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xd2c9c0))
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 8))
                    .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("进入全屏 · ⌃⌘F")
            .accessibilityLabel("进入全屏")
        }
    }

    private var interpolationEnabled: Bool {
        capture.picture.enhancementEnabled && capture.picture.frameInterpolation != .off
    }

    private var motion: MotionReadout {
        MotionReadout(running: capture.isRunning, generated: capture.generatedFPS,
                      state: capture.interpolationStatus,
                      followsContent: capture.picture.skipsExactDuplicateInterpolation,
                      activity: capture.interpolationActivity)
    }

    private var sourceSummary: some View {
        HStack(spacing: 9) {
            Circle().fill(Color(hex: 0x5fd69a)).frame(width: 6, height: 6)
            Text(capture.deviceName).lineLimit(1).truncationMode(.middle).frame(maxWidth: 132)
                .help(capture.deviceName)
            Text(actualBufferResolution).fixedSize()
            Text(L10n.format("采集 %d FPS", capture.measuredFPS)).fixedSize()
            if capture.showsEngineStatus && capture.picture.enhancementEnabled {
                Divider().frame(height: 12)
                Text(enhancementSummary).foregroundStyle(Color(hex: 0xf1a447))
                if interpolationEnabled {
                    // Reserve three digits per counter to avoid moving the surrounding labels.
                    ZStack(alignment: .trailing) {
                        Text(L10n.format("输出 %d FPS（生成 %d）", 100, 100)).hidden().accessibilityHidden(true)
                        Text(L10n.format("输出 %d FPS（生成 %d）", capture.outputFPS, capture.generatedFPS))
                            .foregroundStyle(Color(hex: 0xf1a447))
                    }
                    .fixedSize()
                    .help(motion.target ?? motion.status)
                }
            }
        }
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .lineLimit(1)
        .foregroundStyle(Color(hex: 0xe6ddd4))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.black.opacity(isFullscreen ? 0.68 : 0.25), in: Capsule())
    }

    private var enhancementSummary: String {
        if let enhancedSize = capture.enhancedSize {
            return "\(L10n.text(capture.upscaleEngine)) \(enhancedSize)"
        }
        return L10n.text("增强")
    }

    private var previewArea: some View {
        ZStack {
            if edgeToEdgePreview {
                Color.black
            } else {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(hex: 0x100f10))
            }

            // Keep the preview alive across signal drops and fullscreen transitions so the GPU
            // pipeline is never rebuilt; overlays communicate state instead.
            PreviewLayerView(capture: capture)
                .id(capture.previewRevision)
                .clipShape(RoundedRectangle(cornerRadius: edgeToEdgePreview ? 0 : 17, style: .continuous))
                .padding(edgeToEdgePreview ? 0 : 3)
            if !capture.isRunning && !capture.isFittedWindowPreviewActive {
                waitingForInput
                    .allowsHitTesting(controls.panel == nil)
                    .accessibilityHidden(controls.panel != nil)
            }

            VStack {
                HStack(alignment: .top) {
                    if isFullscreen && capture.isRunning && capture.showsStatusBar && !controls.showsInfo {
                        sourceSummary
                        .transition(.opacity)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 8) {
                        if capture.isRecording {
                            HStack(spacing: 7) {
                                Circle().fill(Color(hex: 0xff5c46)).frame(width: 7, height: 7)
                                Text("REC")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                if let started = capture.recordingStartedAt {
                                    Text(started, style: .timer)
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .monospacedDigit()
                                }
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 8)
                            .background(Color(hex: 0x9e2d20).opacity(0.92), in: Capsule())
                        }
                        if controls.showsInfo {
                            informationPanel
                        }
                    }
                }
                Spacer()
                if let message = capture.statusMessage, message != "正在录制…" {
                    HStack(spacing: 8) {
                        Image(systemName: capture.isRecording ? "record.circle" : "info.circle")
                        Text(L10n.text(message)).lineLimit(2).multilineTextAlignment(.center)
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0xf5e5d5))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                    .background(Color.black.opacity(0.72), in: Capsule())
                    .padding(.bottom, isFullscreen ? 85 : 65)
                }
            }
            .padding(edgeToEdgePreview ? 20 : 18)
        }
        .overlay {
            if !edgeToEdgePreview {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color(hex: 0x65584c).opacity(0.64), lineWidth: 1)
            }
        }
        .shadow(color: .black.opacity(edgeToEdgePreview ? 0 : 0.24), radius: edgeToEdgePreview ? 0 : 22, y: edgeToEdgePreview ? 0 : 12)
        .onTapGesture(count: 2) { NSApp.keyWindow?.toggleFullScreen(nil) }
        .onTapGesture { controls.panel = nil; revealFullscreenControls() }
        .accessibilityElement(children: .contain)
    }

    private var waitingForInput: some View {
        let window = capture.sourceKind == .macWindow
        let denied = window ? capture.windowAccessDenied : capture.permissionDenied
        let pending = !window && capture.cameraPermissionPending
        let connected = capture.selectedVideoID != nil && !capture.videoOptions.isEmpty
        let title: String
        let hint: String
        if window {
            title = L10n.text(capture.selectedMacWindowID == nil ? "选择要显示的窗口" : "等待窗口画面")
            let status = capture.macWindowStatus
            hint = status.flatMap { $0 == title ? nil : $0 } ?? L10n.text("打开要预览的应用，保持窗口可见。")
        } else if pending {
            title = L10n.text("等待摄像头权限")
            hint = L10n.text("请在系统权限弹窗中允许访问摄像头。")
        } else if denied {
            title = L10n.text("需要摄像头权限")
            hint = L10n.text("请在系统设置 › 隐私与安全性 › 摄像头中允许 MoniView。")
        } else if connected {
            title = L10n.text("等待视频信号")
            hint = L10n.text("采集卡已连接，请确认信号源已开机并输出画面。")
        } else {
            title = L10n.text("选择视频输入")
            hint = L10n.text("接入 USB 采集卡，或选择 Mac 窗口。窗口预览需要屏幕录制权限。")
        }
        return VStack(spacing: 14) {
            Image(systemName: denied ? "lock.fill" : (window ? "macwindow" : "rectangle.on.rectangle"))
                .font(.system(size: 29, weight: .medium))
                .foregroundStyle(Color(hex: 0xf1a447))
                .frame(width: 76, height: 66)
                .background(Color(hex: 0xf1a447).opacity(0.10), in: RoundedRectangle(cornerRadius: 20))
            VStack(spacing: 7) {
                Text(title)
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: 0xf2eae2))
                Text(hint)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: 0xbeb4aa))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 390)
            }
            HStack(spacing: 10) {
                if denied {
                    Button("打开系统设置", action: openAccessSettings)
                        .buttonStyle(AmberActionButtonStyle())
                } else if window && !capture.macWindowOptions.isEmpty {
                    windowPicker.frame(width: 255)
                } else if !window && !capture.videoOptions.isEmpty {
                    videoPicker.frame(width: 210).disabled(pending)
                } else {
                    Button(action: refreshSources) {
                        Label("刷新来源", systemImage: "arrow.clockwise")
                    }.buttonStyle(AmberActionButtonStyle())
                }
                Button {
                    guard !capture.isRecording else { return }
                    capture.sourceKind = window ? .device : .macWindow
                } label: {
                    Label(L10n.text(window ? "采集设备" : "Mac 窗口"), systemImage: window ? "cable.connector" : "macwindow")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(Color.white.opacity(0.09), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                if denied || (window ? !capture.macWindowOptions.isEmpty : !capture.videoOptions.isEmpty) {
                    sourceRefreshButton.disabled(pending)
                }
            }
            .disabled(capture.isRecording)
        }
        .opacity(controls.panel == nil ? 1 : 0)
        .padding(.bottom, 48)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isFullscreen ? Color.black : Color(hex: 0x100f10), in: RoundedRectangle(cornerRadius: isFullscreen ? 0 : 19))
    }

    private var quickControls: some View {
        HStack(spacing: 4) {
            let recording = capture.isRecording
            let recordLabel = L10n.text(recording ? "停止录制" : "录制画面")
            Button(action: toggleRecording) {
                DockButtonFace(icon: recording ? "stop.fill" : "record.circle",
                               title: L10n.text(recording ? "停止" : "录制"), active: recording, recording: recording)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("r", modifiers: [.command])
            .disabled(choosingRecordingURL || ((!capture.isRunning || capture.isMacWindowPreviewResizing) && !recording))
            .help(recordLabel + " · ⌘R")
            .accessibilityLabel(recordLabel)

            Rectangle().fill(Color.white.opacity(0.14)).frame(width: 1, height: 30).padding(.horizontal, 4)
            Button {
                controls.showsInfo.toggle()
                revealFullscreenControls()
            } label: {
                DockButtonFace(icon: "waveform.path.ecg", title: L10n.text("信息"), active: controls.showsInfo)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("i")
            .help(L10n.text("画面信息") + " · ⌘I")
            .accessibilityLabel("画面信息")
            .accessibilityValue(L10n.text(controls.showsInfo ? "已选中" : "未选中"))
            panelButton(.clarity, icon: "sparkles.tv", title: "画质", label: "画质增强", key: "1")
            panelButton(.color, icon: "circle.lefthalf.filled", title: "色彩", label: "色彩调节", key: "2")
            panelButton(.settings, icon: "gearshape", title: "设置", label: "采集设置", key: ",")
        }
        .disabled(capture.isFittedWindowPreviewActive)
        .padding(6)
        .background(Color(hex: 0x211e1b).opacity(0.98), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(Color.white.opacity(0.14), lineWidth: 0.7))
        .shadow(color: .black.opacity(0.35), radius: 18, y: 6)
    }

    private func panelButton(_ kind: PanelKind, icon: String, title: String, label: String, key: Character) -> some View {
        let selected = controls.panel == kind || (kind == .settings && controls.panel == .access)
        return Button {
            controls.toggle(kind)
            revealFullscreenControls()
        } label: {
            DockButtonFace(icon: icon, title: L10n.text(title), active: selected)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(KeyEquivalent(key))
        .help(L10n.text(label) + " · ⌘" + String(key))
        .accessibilityLabel(L10n.text(label))
        .accessibilityValue(L10n.text(selected ? "已选中" : "未选中"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func panelHeader(_ kind: PanelKind) -> some View {
        HStack(spacing: 5) {
            switch kind {
            case .clarity:
                panelHeading("画质增强", subtitle: "实时预览处理", icon: "sparkles.tv")
            case .color:
                panelHeading("色彩调节", subtitle: L10n.format("当前：%@ · %@", L10n.text(capture.selectedColorPreset ?? "自定义"), L10n.text(capture.recordIncludesPicture ? "预览与录制" : "仅预览")), icon: "circle.lefthalf.filled")
            case .access:
                Button { controls.panel = .settings } label: {
                    Image(systemName: "chevron.left").frame(width: 28, height: 30)
                }.buttonStyle(.plain).accessibilityLabel("返回采集设置")
                panelHeading("权限与检查", subtitle: "隐私与安全性", icon: "lock.shield")
            case .settings:
                panelHeading("采集设置", subtitle: capture.sourceKind == .macWindow ? "选择本机窗口并设置预览" : "按采集卡支持的格式显示", icon: "gearshape")
                sourceRefreshButton
            }
            Button { controls.panel = nil } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xd9cfc6))
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.07), in: Circle())
                    .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(L10n.text("关闭面板") + " · Esc")
            .accessibilityLabel("关闭面板")
        }
    }

    @ViewBuilder
    private func panelContent(_ kind: PanelKind) -> some View {
        switch kind {
        case .clarity: clarityPanel
        case .color: colorPanel
        case .settings: settingsPanel
        case .access: AccessPanel()
        }
    }

    private var informationPanel: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Circle().fill(capture.isRunning ? Color(hex: 0x5fd69a) : .gray).frame(width: 5, height: 5)
                Text(capture.isRunning ? capture.deviceName : L10n.text("等待输入画面")).font(.system(size: 11, weight: .semibold)).lineLimit(1)
                Spacer(minLength: 0)
                if capture.isRunning {
                    Button { expandedInformation.toggle() } label: {
                        Image(systemName: expandedInformation ? "chevron.up" : "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                            .contentShape(Rectangle())
                    }.buttonStyle(.plain)
                        .help(L10n.text(expandedInformation ? "收起诊断数据" : "展开诊断数据"))
                        .accessibilityLabel(L10n.text(expandedInformation ? "收起诊断数据" : "展开诊断数据"))
                }
                Button { controls.showsInfo = false } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .semibold))
                        .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).help("关闭画面信息").accessibilityLabel("关闭画面信息")
            }
            if capture.isRunning {
                frameMetrics
                HStack {
                    Text(actualBufferResolution)
                    Spacer(minLength: 0)
                    Text(actualBufferPixelFormat)
                }.font(.system(size: 10, design: .monospaced)).foregroundStyle(Color(hex: 0xb5aaa0))
                HStack {
                    Text(capture.picture.enhancementEnabled
                        ? L10n.text(capture.upscaleEngine) + (capture.picture.upscaleTarget == .native ? "" : " · " + L10n.text(capture.picture.upscaleTarget.rawValue))
                        : L10n.text("画质增强已关闭"))
                    Spacer(minLength: 0)
                    Text(String(format: "GPU %.1f ms", capture.gpuMilliseconds))
                }.font(.system(size: 9, design: .monospaced)).foregroundStyle(Color(hex: 0xaaa199))
                if capture.picture.enhancementEnabled, let enhancedSize = capture.enhancedSize {
                    Text(L10n.format("实际处理 %@ · 目标上限 %@", enhancedSize, L10n.text(capture.picture.upscaleTarget.rawValue)))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(Color(hex: 0xaaa199))
                }
                if let contentFPS = capture.detectedContentFPS {
                    Text(L10n.format("实际约 %d 帧", Int(contentFPS.rounded())))
                }
                if interpolationEnabled {
                    let readout = motion
                    Text(readout.target ?? readout.status)
                        .foregroundStyle(Color(hex: 0xe9a24d))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if expandedInformation {
                    Text(L10n.format("渲染 %d FPS · 采集丢帧 %d", capture.renderedFPS, capture.droppedFrames))
                    if interpolationEnabled && capture.interpolationBudgetMS > 0 {
                        Text(L10n.format("插帧预算 %.0f%% · %.1f ms", capture.interpolationCostMS / capture.interpolationBudgetMS * 100, capture.interpolationCostMS))
                    }
                    if capture.presentationIntervalP95MS > 0 {
                        Text(L10n.format("呈现间隔 P95 %.1f ms", capture.presentationIntervalP95MS))
                    }
                    if interpolationEnabled && capture.picture.skipsExactDuplicateInterpolation {
                        Text(L10n.format("跳过重复插帧 %d 对/秒", capture.skippedDuplicatePairsPerSecond))
                    }
                    Text(L10n.format("回调→GPU %.1f ms · P95 %.1f", capture.processingMilliseconds, capture.processingP95))
                    Text(L10n.format("等待/CPU %.1f ms", max(0, capture.processingMilliseconds - capture.gpuMilliseconds)))
                    Text(L10n.text(capture.picture.lowLatency ? "低延迟 · 按显示尺寸处理" : "按完整目标尺寸处理"))
                    if capture.isRecording || capture.recordingVideoDrops + capture.recordingAudioDrops > 0 {
                        Text(L10n.format("录制丢弃 · 视频 %d / 音频 %d", capture.recordingVideoDrops, capture.recordingAudioDrops))
                    }
                }
            }
            HStack(spacing: 6) {
                Button { capture.setMuted(!capture.isMuted) } label: {
                    Image(systemName: capture.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .foregroundStyle(Color(hex: 0xe9a24d))
                        .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).help("静音监听 · ⌘⇧M")
                    .accessibilityLabel(L10n.text(capture.isMuted ? "恢复监听" : "静音"))
                Text(L10n.text(capture.isMuted ? "静音" : capture.audioStatus)).lineLimit(1).help(L10n.text(capture.audioStatus))
                Spacer(minLength: 0)
                ProgressView(value: audioLevelValue).tint(Color(hex: 0xec8718)).frame(width: 35)
            }.font(.system(size: 9))
        }
        .font(.system(size: 10, design: .monospaced))
        .foregroundStyle(Color(hex: 0xe5dcd3))
        .padding(10)
        .frame(width: 212, alignment: .leading)
        .background(Color.black.opacity(0.84), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.white.opacity(0.1), lineWidth: 0.7))
    }

    private var frameMetrics: some View {
        HStack(spacing: 6) {
            informationMetric("采集", value: String(capture.measuredFPS))
            informationMetric("源帧", value: String(capture.presentedSourceFPS))
            informationMetric("生成", value: String(capture.generatedFPS))
            informationMetric("输出", value: String(capture.outputFPS))
                .foregroundStyle(Color(hex: 0xffb957))
        }
        .help(L10n.text("每秒呈现的源帧和生成帧合计为输出，分别取整可能相差一帧。"))
    }

    private func informationMetric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L10n.text(title))
                .font(.system(size: 10, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .foregroundStyle(Color(hex: 0xc8bfb7))
            Text(value)
                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                .accessibilityLabel(value + " FPS")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var actualBufferResolution: String {
        guard let (buffer, _, _) = capture.frames.latest() else { return "—" }
        return "\(CVPixelBufferGetWidth(buffer)) × \(CVPixelBufferGetHeight(buffer))"
    }

    private var actualBufferPixelFormat: String {
        guard let (buffer, _, _) = capture.frames.latest() else { return "—" }
        let value = CVPixelBufferGetPixelFormatType(buffer)
        return String(bytes: [UInt8((value >> 24) & 255), UInt8((value >> 16) & 255), UInt8((value >> 8) & 255), UInt8(value & 255)], encoding: .ascii) ?? "—"
    }

    private func upscaleTargetTitle(_ target: UpscaleTarget) -> String {
        switch target {
        case .native: return "原始输入"
        case .fullHD: return "1080p · 长边 1920 px"
        case .qhd: return "2K · 长边 2560 px"
        case .uhd: return "4K · 长边 3840 px"
        case .screen: return "匹配屏幕"
        }
    }

    /// Preset caption for the resolved configuration. A capability fallback (Flow in
    /// place of the quality tier, or no engine at all) must not be described as the
    /// combination the preset would have applied.
    private var qualityPresetSummary: String {
        guard capture.picture.enhancementEnabled else { return "已暂停增强和插帧，重新开启可恢复设置。" }
        guard let name = capture.selectedQualityPreset else { return "已自定义：下列选项可继续调整。" }
        let engine = capture.picture.frameInterpolation
        switch name {
        case "原生增强":
            return "原生帧率 · 匹配屏幕 · 增强 1.00；开启插帧可继续微调。"
        case "流畅优先":
            switch engine {
            case .flowBlend: return "匹配屏幕 · 光流插帧 · 采集节奏 · 增强 0.60"
            case .quality: return "匹配屏幕 · 高档插帧 · 采集节奏 · 增强 0.60"
            case .off: return "匹配屏幕 · 插帧不可用，已关闭 · 增强 0.60"
            default: return "匹配屏幕 · 可用插帧 · 采集节奏 · 增强 0.60"
            }
        default:
            switch engine {
            case .quality: return "匹配屏幕 · 高档插帧 · 跟随内容 · 增强 0.80"
            case .flowBlend: return "匹配屏幕 · 光流插帧（回退）· 跟随内容 · 增强 0.80"
            case .off: return "匹配屏幕 · 插帧不可用，已关闭 · 增强 0.80"
            default: return "匹配屏幕 · 可用插帧 · 跟随内容 · 增强 0.80"
            }
        }
    }

    private var clarityPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Presets first: picking one is the whole flow for most sessions.
            HStack(spacing: 7) {
                ForEach(CaptureManager.qualityPresets, id: \.name) { preset in
                    presetButton(preset.name, quality: true)
                }
            }
            .padding(4)
            .background(Color.black.opacity(0.2), in: Capsule())
            Text(L10n.text(qualityPresetSummary))
                .font(.system(size: 10))
                .foregroundStyle(Color(hex: 0xb6aca3))
            VStack(alignment: .leading, spacing: 9) {
                settingsToggle("启用画质增强", isOn: $capture.picture.enhancementEnabled)
                settingsToggle("平滑插帧", isOn: Binding(
                    get: { interpolationEnabled },
                    set: { enabled in
                        var next = capture.picture
                        if enabled {
                            next.preferredInterpolationQuality = FrameInterpolationMode.availableQuality(
                                next.preferredInterpolationQuality ?? .flowBlend, supported: availableInterpolationQualities)
                        }
                        next.setInterpolationEnabled(enabled)
                        capture.picture = next
                    }))
                    .disabled(!capture.picture.enhancementEnabled || availableInterpolationQualities.isEmpty)
                    .help(L10n.text("按所选节奏生成中间帧，自动选择 2× 或支持的 3×。实际输出受屏幕刷新率与处理耗时限制。"))
                qualityAdvancedSettings
                if interpolationEnabled {
                    interpolationReadout
                } else if capture.picture.enhancementEnabled && availableInterpolationQualities.isEmpty {
                    Text(L10n.text("插帧不可用"))
                        .font(.system(size: 11)).foregroundStyle(Color(hex: 0xc5b9ad))
                }
                if recordingFreezesColor {
                    Text("本次录制使用开始时的设置")
                        .font(.system(size: 10)).foregroundStyle(Color(hex: 0xb6aca3))
                }
            }
            .padding(12)
            .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
        }
    }

    /// Enhancement settings shown directly under the presets: presets set the starting
    /// point, and every individual control stays visible for finer tuning.
    private var qualityAdvancedSettings: some View {
        VStack(alignment: .leading, spacing: 9) {
            Divider().overlay(Color.white.opacity(0.06))

            settingsToggle("低延迟模式", isOn: $capture.picture.lowLatency)
                .help(L10n.text("按实际显示尺寸处理，优先保持实时帧率；目标是放大上限。"))
            labeledSlider("增强强度", value: $capture.picture.enhancementStrength, range: 0...1, format: "%.2f",
                          fieldWidth: enhancementFieldWidth)
                .disabled(!capture.picture.enhancementEnabled)
            labeledPicker("放大方式", selection: Binding(
                get: { capture.picture.upscaleMethod.availableMethod(aiSupported: AIUpscalerSupport.isSupported && capture.picture.frameInterpolation == .off) },
                set: { capture.picture.upscaleMethod = $0 }),
                choices: UpscaleMethod.allCases.filter { $0 != .ai || (AIUpscalerSupport.isSupported && capture.picture.frameInterpolation == .off) }.map { PickerChoice(value: $0, title: L10n.text($0.rawValue)) })
                .disabled(!capture.picture.enhancementEnabled)
            labeledPicker("放大目标", selection: $capture.picture.upscaleTarget,
                choices: UpscaleTarget.allCases.map { PickerChoice(value: $0, title: L10n.text(upscaleTargetTitle($0))) })
                .disabled(!capture.picture.enhancementEnabled)
                .help(L10n.text("支持时可选 AI 超分，否则回退空间放大。匹配屏幕使用当前显示器的绘制像素尺寸，不保证与面板物理像素一一对应。不会改变采集输入分辨率。"))
            if interpolationEnabled, capture.picture.upscaleMethod == .ai {
                Text("AI 超分暂停，关闭插帧后恢复")
                    .font(.system(size: 10)).foregroundStyle(Color(hex: 0xb6aca3))
            } else if capture.picture.enhancementEnabled, capture.picture.upscaleMethod == .ai, !capture.aiUpscaleStatus.isEmpty {
                Text(L10n.text(capture.aiUpscaleStatus))
                    .font(.system(size: 10)).foregroundStyle(Color(hex: 0xb6aca3))
            }
            Divider().overlay(Color.white.opacity(0.06))
            // With interpolation off this control has no value to show, so it states that
            // and greys out instead of presenting an empty box that still looks operable.
            labeledPicker("插帧质量", selection: Binding(
                get: { interpolationEnabled ? capture.picture.frameInterpolation : .off },
                set: { quality in
                    var next = capture.picture
                    next.applyInterpolationPreset(quality)
                    capture.picture = next
                }),
                choices: interpolationQualityChoices)
                .disabled(!interpolationEnabled)
                .help(L10n.text(!interpolationEnabled
                    ? "插帧已关闭；打开「平滑插帧」后可选择质量档位。"
                    : "低档自适应降低中间帧分辨率；中、高档保持各自上限；光流 Beta 为自研引擎。"))
            // These only mean something while interpolation is on. Leaving them
            // operable with interpolation off let the force flag stay set on its own,
            // which then looked like the app ignoring performance limits.
            settingsToggle("强制尝试插帧", isOn: interpolationOption($capture.picture.forceFrameInterpolation))
                .disabled(!interpolationEnabled)
                .help(L10n.text("持续尝试插帧，超预算时先减少放大处理；仍受屏幕刷新率、有效输入和呈现期限限制。"))
            settingsToggle("跟随内容帧率", isOn: interpolationOption($capture.picture.skipsExactDuplicateInterpolation))
                .disabled(!interpolationEnabled)
                .help(L10n.text("开启按不同内容画面的时间插帧，关闭按采集节奏插帧；不改变采集档位。"))
        }
    }

    /// Pausing the parent hides inactive switches without discarding user preferences.
    private func interpolationOption(_ option: Binding<Bool>) -> Binding<Bool> {
        Binding(get: { interpolationEnabled && option.wrappedValue },
                set: { if interpolationEnabled { option.wrappedValue = $0 } })
    }

    private var availableInterpolationQualities: [FrameInterpolationMode] {
        FrameInterpolationMode.allCases.filter { $0 != .off && FrameInterpolatorSupport.isSupported($0) }
    }

    private var interpolationQualityChoices: [PickerChoice<FrameInterpolationMode>] {
        let current = interpolationEnabled ? capture.picture.frameInterpolation : .off
        var choices = availableInterpolationQualities.map { PickerChoice(value: $0, title: L10n.text($0.title)) }
        if current == .off {
            choices.insert(PickerChoice(value: .off, title: L10n.text("插帧关闭")), at: 0)
        } else if !availableInterpolationQualities.contains(current) {
            choices.insert(PickerChoice(value: current, title: L10n.text(current.title) + " · " + L10n.text("插帧不可用")), at: 0)
        }
        return choices
    }

    /// Live interpolation readout, shown only while interpolation is on.
    private var interpolationReadout: some View {
        let readout = motion
        return VStack(alignment: .leading, spacing: 8) {
            Divider()
            if capture.isRunning {
                HStack(spacing: 6) {
                    frameMetrics
                    Text("FPS").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 6) {
                Text(readout.target ?? readout.status)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(Color(hex: 0xf1b666))
                Spacer(minLength: 0)
                Button {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") { NSWorkspace.shared.open(url) }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "display")
                        if capture.displayMaximumFPS > 0 {
                            Text(String(format: "%.0f Hz", capture.displayMaximumFPS))
                        }
                    }
                    .frame(minHeight: 26).contentShape(Rectangle())
                }
                .buttonStyle(.plain).help("显示器设置…").accessibilityLabel("显示器设置…")
            }
            if capture.isRunning && !capture.picture.skipsExactDuplicateInterpolation {
                HStack(spacing: 6) {
                    if let fps = capture.stableContentFPS,
                       GameMotionHint.shouldSuggestFollow(follow: false, measured: capture.measuredFPS, content: fps) {
                        Text(L10n.format("内容约 %d FPS，采集含重复帧。", Int(fps.rounded())))
                        Spacer(minLength: 0)
                        Button("按内容插帧") { capture.picture.skipsExactDuplicateInterpolation = true }
                            .buttonStyle(.link)
                    } else {
                        Text("按采集节奏插帧，重复画面也会参与。")
                    }
                }
                .font(.system(size: 10)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.85).frame(height: 18)
            }
            if capture.isRunning && capture.interpolationBudgetMS > 0 {
                Text(L10n.format("插帧预算 %.0f%% · %.1f ms", capture.interpolationCostMS / capture.interpolationBudgetMS * 100, capture.interpolationCostMS))
                    .foregroundStyle(capture.interpolationCostMS > capture.interpolationBudgetMS ? Color.orange : Color(hex: 0xb5aaa0))
                    .help(L10n.text("处理预算不是整机 GPU 占用率；详细尺寸与呈现统计见画面信息。"))
            }
        }
        .font(.system(size: 11).monospacedDigit())
    }

    private var recordingFreezesColor: Bool { capture.isRecording && capture.recordIncludesPicture }

    private var colorPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 7) {
                presetButton("自然")
                presetButton("鲜艳")
                presetButton("电影")
            }
            .padding(4)
            .background(Color.black.opacity(0.2), in: Capsule())
            .disabled(recordingFreezesColor)
            // This panel exists to adjust colour, so its sliders stay on the surface
            // under the presets; hiding them here would hide the point of the panel.
            VStack(spacing: 13) {
                labeledSlider("高光恢复", value: $capture.picture.highlightRecovery, range: 0...0.5, format: "%.2f")
                labeledSlider("亮度", value: $capture.picture.brightness, range: -0.5...0.5, format: "%+.2f")
                labeledSlider("对比度", value: $capture.picture.contrast, range: 0.5...1.5, format: "%.2f")
                labeledSlider("饱和度", value: $capture.picture.saturation, range: 0...2, format: "%.2f")
                labeledSlider("鲜艳度", value: $capture.picture.vibrance, range: -1...1, format: "%+.2f")
            }
            .padding(13)
            .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))
            .disabled(recordingFreezesColor)
            if recordingFreezesColor {
                Text("本次录制使用开始时的设置")
                    .font(.system(size: 10))
                    .foregroundStyle(Color(hex: 0xb6aca3))
            }
        }
    }

    private func openAccessSettings() {
        (capture.sourceKind == .macWindow ? PrivacyPane.screen : PrivacyPane.camera).open()
    }

    private var windowPicker: some View {
        AlignedPicker(title: "Mac 窗口", choices:
            [PickerChoice(value: UInt32?.none, title: L10n.text("选择要显示的窗口"))] +
            capture.macWindowOptions.map { PickerChoice(value: Optional($0.id), title: $0.displayTitle) },
            selection: $capture.selectedMacWindowID)
            .disabled(capture.isRecording || capture.macWindowOptions.isEmpty)
    }

    private var videoPicker: some View {
        AlignedPicker(title: "视频设备", choices:
            (capture.selectedVideoID == nil ? [PickerChoice(value: Optional<String>.none,
                title: L10n.text(capture.videoOptions.isEmpty ? "未连接" : "选择视频输入"))] : []) +
            capture.videoOptions.map { PickerChoice(value: Optional($0.id), title: $0.name) },
            selection: Binding(get: { capture.selectedVideoID }, set: { capture.selectVideoDevice(id: $0) }))
            .disabled(capture.isRecording || capture.videoOptions.isEmpty)
    }

    private func refreshSources() {
        guard !capture.isRecording else { return }
        capture.refreshDevices()
        capture.refreshMacWindows()
    }

    private var sourceRefreshButton: some View {
        Button(action: refreshSources) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(hex: 0xe9a24d))
                .frame(width: 30, height: 30)
                .background(Color.white.opacity(0.06), in: Circle())
                .frame(width: iconButtonHitTarget, height: iconButtonHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(L10n.text("刷新来源"))
        .accessibilityLabel("刷新来源")
        .disabled(capture.isRecording)
    }

    private var settingsPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 11) {
                labeledPicker("画面来源", fieldWidth: 195,
                    selection: $capture.sourceKind,
                    choices: CaptureSourceKind.allCases.map { PickerChoice(value: $0, title: L10n.text($0.rawValue)) })
                    .disabled(capture.isRecording)
                if capture.sourceKind == .macWindow {
                    sourceField("Mac 窗口", picker: windowPicker)
                    Button(L10n.text("贴合原窗口（实验）")) {
                        capture.fittedWindowPreview.start()
                    }
                    .disabled(!capture.isRunning || capture.isRecording || isFullscreen)
                    Text(L10n.text("仅支持同屏普通窗口。鼠标操作原应用，点击菜单栏图标或 Dock 返回 MoniView。"))
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: 0xb6aca3))
                        .fixedSize(horizontal: false, vertical: true)
                    if let message = capture.fittedWindowPreviewMessage {
                        Text(L10n.text(message))
                            .font(.system(size: 10))
                            .foregroundStyle(Color(hex: 0xf2a23a))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let status = capture.macWindowStatus {
                        Text(L10n.text(status))
                            .font(.system(size: 10))
                            .foregroundStyle(Color(hex: 0xb6aca3))
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(L10n.text("捕获本机窗口，勾选系统录屏授权后生效。只显示窗口内容，不影响原程序。"))
                            .font(.system(size: 10))
                            .foregroundStyle(Color(hex: 0xb6aca3))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                // A window source has no capture-device controls to show; hiding them
                // keeps the panel honest instead of leaving dead pickers behind.
                if capture.sourceKind == .device {
                    sourceField("视频设备", picker: videoPicker)
                }
                if capture.sourceKind == .macWindow ? capture.windowAccessDenied : capture.permissionDenied {
                    Button("打开系统设置", action: openAccessSettings).buttonStyle(.link)
                }
                if capture.sourceKind == .device && !capture.formatOptions.isEmpty {
                    labeledPicker("分辨率", fieldWidth: 195,
                        selection: Binding(get: { capture.selectedFormatID }, set: { capture.selectFormat(id: $0) }),
                        choices: capture.formatOptions.map { PickerChoice(value: Optional($0.id), title: $0.title) })
                        .disabled(capture.isRecording)

                    HStack(spacing: 8) {
                        Text(L10n.text("帧率"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color(hex: 0xc8bfb7))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        HStack(spacing: 5) {
                            HStack(spacing: 1) {
                                fpsButton(0, title: "自动")
                                ForEach(quickFrameRates, id: \.self) { fps in
                                    fpsButton(fps, title: CaptureFrameRatePolicy.shortcutTitle(fps))
                                }
                            }
                            .padding(3)
                            .background(Color.black.opacity(0.28), in: Capsule())
                            let measured = capture.detectedContentFPS.map {
                                L10n.format("实际约 %d 帧", Int($0.rounded()))
                            } ?? L10n.text("实际待测")
                            ViewThatFits(in: .horizontal) {
                                Text(measured).fixedSize()
                                Text(capture.detectedContentFPS.map { "≈\(Int($0.rounded())) fps" } ?? "—")
                                    .fixedSize()
                            }
                            .font(.system(size: 9).monospacedDigit())
                            .foregroundStyle(Color(hex: 0xc8bfb7))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .help(measured).accessibilityLabel(measured)
                        }
                        .frame(width: 195, alignment: .leading)
                    }

                    // The shortcut row above is the everyday control; this picker carries every
                    // advertised value, including fractional rates and high-rate modes, so nothing
                    // becomes unreachable. Interpolation's content-follow switch lives in
                    // the enhancement panel, so this row only changes hardware sampling.
                    HStack(alignment: .center, spacing: 8) {
                        Text(L10n.text("完整帧率"))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color(hex: 0xc8bfb7))
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        AlignedPicker(title: "完整帧率",
                            choices: capture.frameRateOptions.map { PickerChoice(value: $0, title: $0 == 0 ? L10n.text("自动") : String(format: "%.2f FPS", $0)) },
                            selection: Binding(get: { capture.selectedFrameRate }, set: { capture.selectFrameRateValue($0) }))
                            .frame(width: 195, height: 27)
                            .disabled(capture.isRecording)
                            .help(L10n.text("采集档位决定采样上限。识别变化的内容帧率，建议保留 60 帧采集；插帧的跟随开关不会改变采集档位。"))
                    }
                }
                labeledPicker("画面比例", fieldWidth: 195, selection: Binding(
                    get: { capture.effectiveAspectMode }, set: { capture.aspectMode = $0 }),
                    choices: AspectMode.allCases.map { PickerChoice(value: $0, title: L10n.text($0.rawValue)) })
                Text(L10n.text(capture.effectiveAspectMode == .stretch ? "铺满窗口，画面比例可能变形。" : (capture.effectiveAspectMode == .fill ? "保持比例，裁切超出窗口的部分。" : "保持比例，完整显示画面。")))
                    .font(.system(size: 10))
                    .foregroundStyle(Color(hex: 0xb6aca3))
            }
            .padding(12)
            .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))

            // Audio stays on the surface: it is adjusted while using the app, not during
            // first-time setup. Recording and status display are set once, so they stay
            // reachable behind one disclosure.
            VStack(alignment: .leading, spacing: 14) {
                labeledPicker("音频输入", fieldWidth: 195,
                    selection: Binding(get: { capture.selectedAudioID }, set: { capture.selectAudioDevice(id: $0, persist: true) }),
                    choices: [PickerChoice(value: Optional<String>.none, title: L10n.text("关闭音频输入"))] + capture.audioOptions.map { PickerChoice(value: Optional($0.id), title: $0.name) })
                    .disabled(capture.isRecording)
                if capture.audioStatus == "需要麦克风权限" {
                    Button("打开麦克风设置") { PrivacyPane.microphone.open() }.buttonStyle(.link)
                }
                audioMonitoringControls
            }
            .padding(12)
            .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 12))

            Button {
                controls.panel = .access
            } label: {
                HStack {
                    Label("权限与检查", systemImage: "lock.shield")
                    Spacer()
                    if capture.permissionDenied || capture.windowAccessDenied || capture.audioStatus == "需要麦克风权限" {
                        Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.orange)
                    }
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 12).frame(minHeight: 28).contentShape(Rectangle())
            }.buttonStyle(.plain)

            DisclosureGroup {
                VStack(spacing: 14) {
                    settingsToggle("录制预览色彩和锐化", isOn: $capture.recordIncludesPicture)
                        .disabled(capture.isRecording)
                    settingsToggle("显示设备状态", isOn: $capture.showsStatusBar)
                    settingsToggle("显示增强状态", isOn: Binding(
                        get: { capture.showsStatusBar && capture.showsEngineStatus },
                        set: { capture.showsEngineStatus = $0 }))
                        .disabled(!capture.showsStatusBar)
                        .help(L10n.text("开启设备状态后，在顶部显示增强与插帧数据。"))
                }
                .padding(.top, 8)
            } label: {
                Text(L10n.text("录制与状态"))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xd9cfc6))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .padding(.vertical, 5)
            }
            .padding(.horizontal, 12)
            HStack(spacing: 8) {
                Image(systemName: "info.circle")
                Text(L10n.text(capture.isRecording ? "停止录制后可更换设备。" :
                    capture.sourceKind == .macWindow ? "原应用需要保持打开；窗口预览不会提高原应用帧率。" : "分辨率和帧率受采集卡硬件限制。"))
            }
            .font(.system(size: 10))
            .foregroundStyle(Color(hex: 0xb6aca3))
        }
    }

    private var audioMonitoringControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider().overlay(Color.white.opacity(0.06))

            // Status, volume and mute read as one row: the title and level meter share
            // the line, and the slider sits under a compact mute switch.
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("声音监听")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xe6ddd4))
                Text(L10n.text(capture.audioStatus))
                    .font(.system(size: 10))
                    .foregroundStyle(Color(hex: 0xb6aca3))
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .help(L10n.text(capture.audioStatus))
                Spacer(minLength: 8)
                Text("\(Int(capture.audioVolume * 100))%")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(hex: 0xc8bfb7))
            }

            HStack(spacing: 8) {
                Toggle(isOn: Binding(
                    get: { capture.isMuted },
                    set: { capture.setMuted($0) }
                )) {
                    Text("静音")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Color(hex: 0xc8bfb7))
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                .fixedSize()

                Slider(value: Binding(
                    get: { Double(capture.audioVolume) },
                    set: { capture.setAudioVolume(Float($0)) }
                ), in: 0...1)
                .tint(Color(hex: 0xec8718))
                .accessibilityLabel(L10n.text("声音监听"))
                .accessibilityValue("\(Int(capture.audioVolume * 100))%")

                Text("电平")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color(hex: 0xb6aca3))
                    .fixedSize()
                ProgressView(value: audioLevelValue)
                    .progressViewStyle(.linear)
                    .tint(Color(hex: 0xec8718))
                    // Fixed width: the percentage label beside it changes between one and three
                    // glyphs, and a flexible bar was re-laid-out with it, so the meter visibly
                    // grew and shrank once per second.
                    .frame(width: 54, alignment: .leading)
                    .accessibilityLabel(L10n.text("电平"))
                    .accessibilityValue("\(Int(audioLevelValue * 100))%")
                Text("\(Int(audioLevelValue * 100))%")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(hex: 0xaaa199))
                    .frame(width: 26, alignment: .trailing)
            }
        }
        .padding(.vertical, 2)
    }

    private func panelHeading(_ title: String, subtitle: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(Color(hex: 0xf1a13a))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.text(title)).font(.system(size: 15, weight: .semibold))
                Text(L10n.text(subtitle)).font(.system(size: 10)).foregroundStyle(Color(hex: 0xb6aca3))
            }
            Spacer()
        }
        .foregroundStyle(Color(hex: 0xf3ece5))
    }

    /// Width of the picker fields in this panel. A slider given this field width puts its track
    /// on exactly the same column as the pickers beneath it, so those rows share one right edge
    /// instead of the track running wider than every box below it.
    private var enhancementFieldWidth: CGFloat { 170 }

    /// A labelled slider. The default form runs the track to the panel edge, which suits a
    /// column of sliders such as the colour panel. Passing a field width instead right-aligns
    /// the whole caption-value-track group onto the picker column beneath it.
    private func labeledSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>,
                               format: String, fieldWidth: CGFloat? = nil) -> some View {
        HStack(spacing: 9) {
            Text(L10n.text(title))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(hex: 0xc8bfb7))
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .frame(width: fieldWidth != nil ? 76 : (Bundle.main.preferredLocalizations.first?.hasPrefix("zh") == true ? 58 : 108), alignment: .leading)
            if fieldWidth != nil { Spacer(minLength: 0) }
            Text(String(format: format, value.wrappedValue))
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Color(hex: 0xaaa199))
                .frame(width: 38, alignment: .trailing)
            let track = Slider(value: value, in: range)
                .tint(Color(hex: 0xec8718))
                .accessibilityLabel(L10n.text(title))
                .accessibilityValue(String(format: format, value.wrappedValue))
            if let fieldWidth {
                track.frame(width: fieldWidth)
            } else {
                track
            }
        }
    }

    private func settingsToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(L10n.text(title))
                .font(.system(size: 12))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .tint(Color(hex: 0xe99129))
    }

    private func sourceField(_ title: String, picker: some View) -> some View {
        HStack(spacing: 8) {
            Text(L10n.text(title))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(hex: 0xc8bfb7))
                .frame(maxWidth: .infinity, alignment: .leading)
            picker.frame(width: 195, height: 27)
        }
    }

    private func labeledPicker<Selection: Hashable>(
        _ title: String,
        fieldWidth: CGFloat = 170,
        selection: Binding<Selection>,
        choices: [PickerChoice<Selection>]
    ) -> some View {
        HStack(spacing: 8) {
            Text(L10n.text(title))
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Color(hex: 0xc8bfb7))
                .frame(maxWidth: .infinity, alignment: .leading)
            AlignedPicker(title: title, choices: choices, selection: selection)
                .frame(width: fieldWidth, height: 27)
        }
    }

    private func presetButton(_ title: String, quality: Bool = false) -> some View {
        let selected = (quality ? capture.selectedQualityPreset : capture.selectedColorPreset) == title
        return Button {
            if quality { capture.applyQualityPreset(title) }
            else { capture.applyPreset(title) }
        } label: {
            Text(L10n.text(title))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(selected ? Color(hex: 0x2d1b0b) : Color(hex: 0xf2e9df))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(selected ? Color(hex: 0xf2a340) : Color.white.opacity(0.055), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityValue(L10n.text(selected ? "已选中" : "未选中"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var quickFrameRates: [Double] {
        let rates = CaptureFrameRatePolicy.shortcuts(supportedRates: capture.frameRateOptions,
                                                     selectedRate: capture.selectedFrameRate, limit: 4)
        // Fractional labels need more space; keep three shortcuts alongside the content
        // reading rather than rounding away their precision or hiding the current choice.
        return rates.contains(where: { CaptureFrameRatePolicy.shortcutTitle($0).count > 3 })
            ? CaptureFrameRatePolicy.shortcuts(supportedRates: capture.frameRateOptions,
                                                selectedRate: capture.selectedFrameRate, limit: 3)
            : rates
    }

    private func fpsButton(_ fps: Double, title: String) -> some View {
        let selected = abs(capture.selectedFrameRate - fps) < 0.001
        // Same-resolution pixel formats can advertise different frame rates;
        // configureFormat selects the compatible variant when needed.
        let isSupported = capture.frameRateOptions.contains { abs($0 - fps) < 0.001 }

        return Button {
            capture.selectFrameRateValue(fps)
        } label: {
            Text(L10n.text(title))
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(isSupported ? Color(hex: 0xf1e9e1) : Color(hex: 0x6d6660))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(minWidth: fps == 0 ? 32 : (quickFrameRates.count == 4 ? 25 : 28))
                .padding(.horizontal, title.count > 3 ? 2 : 0)
                .padding(.vertical, 7)
                .background(selected ? Color(hex: 0x635850) : .clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!isSupported || capture.isRecording || capture.formatOptions.isEmpty)
        .accessibilityValue(L10n.text(selected ? "已选中" : "未选中"))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var audioLevelValue: Double {
        min(max(Double(capture.audioLevel), 0), 1)
    }

    private func revealFullscreenControls() {
        guard isFullscreen else { return }
        fullscreenControlsVisible = true
        controlsHideWorkItem?.cancel()
        if controls.panel == nil { scheduleFullscreenControlsHide() }
    }

    private func scheduleFullscreenControlsHide() {
        controlsHideWorkItem?.cancel()
        let workItem = DispatchWorkItem {
            if controls.panel != nil {
                fullscreenControlsVisible = true
                return
            }
            fullscreenControlsVisible = false
            if isFullscreen { NSCursor.setHiddenUntilMouseMoves(true) }
        }
        controlsHideWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: workItem)
    }

    private func toggleRecording() {
        if capture.isRecording {
            capture.stopRecording()
            return
        }
        guard !choosingRecordingURL, capture.isRunning, !capture.isFittedWindowPreviewActive,
              !capture.isMacWindowPreviewResizing, let window = NSApp.mainWindow else { return }
        choosingRecordingURL = true

        let panel = NSSavePanel()
        if let folder = SaveFolder.shared.url { panel.directoryURL = folder }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        panel.nameFieldStringValue = "MoniView-\(formatter.string(from: .now)).mov"
        panel.allowedContentTypes = [.quickTimeMovie]
        panel.canCreateDirectories = true
        panel.beginSheetModal(for: window) { response in
            choosingRecordingURL = false
            guard response == .OK, let url = panel.url else { return }
            capture.startRecording(to: url)
        }
    }
}

private struct PanelReveal: ViewModifier {
    let opacity: Double
    let scale: CGFloat
    let offset: CGFloat

    func body(content: Content) -> some View {
        content.opacity(opacity).scaleEffect(scale, anchor: .bottom).offset(y: offset)
    }
}

/// A single card owns its size while its content changes. Sequential fades avoid
/// overlapping controls; cancelled switch tasks cannot publish an older selection.
private struct FloatingControlPanel<Heading: View, Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let panel: PanelKind
    let availableHeight: CGFloat
    let heading: (PanelKind) -> Heading
    let content: (PanelKind) -> Content
    @State private var displayedPanel: PanelKind
    @State private var contentVisible = true
    @State private var headingHeight: CGFloat = 64
    @State private var contentHeight: CGFloat = 560
    @State private var hasMeasuredContent = false

    init(panel: PanelKind, availableHeight: CGFloat, @ViewBuilder heading: @escaping (PanelKind) -> Heading,
         @ViewBuilder content: @escaping (PanelKind) -> Content) {
        self.panel = panel
        self.availableHeight = availableHeight
        self.heading = heading
        self.content = content
        _displayedPanel = State(initialValue: panel)
    }

    var body: some View {
        VStack(spacing: 0) {
            heading(displayedPanel)
                .padding(.horizontal, 16).padding(.vertical, 13)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headingHeight = $0 + 1 }
            Divider()
            ScrollView {
                content(displayedPanel)
                    .padding(16)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        geometry.size.height
                    } action: { height in
                        guard height > 0, abs(height - contentHeight) > 0.5 else { return }
                        let animation: Animation? = hasMeasuredContent && !reduceMotion
                            ? .easeInOut(duration: 0.2) : nil
                        withAnimation(animation) {
                            contentHeight = height
                            hasMeasuredContent = true
                        }
                    }
            }
            .id(displayedPanel) // A different panel starts at the top of its own scroll content.
            .scrollBounceBehavior(.basedOnSize)
            .scrollIndicators(.automatic)
            .scrollIndicatorsFlash(onAppear: true)
            .frame(height: min(contentHeight, max(1, availableHeight - headingHeight)))
        }
        .opacity(contentVisible ? 1 : 0)
        .allowsHitTesting(contentVisible && displayedPanel == panel)
        .accessibilityHidden(!contentVisible || displayedPanel != panel)
        .frame(width: 380)
        .background(Color(hex: 0x24211e).opacity(0.985))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
            .stroke(Color.white.opacity(0.12), lineWidth: 0.7))
        .shadow(color: .black.opacity(0.35), radius: 24, y: 8)
        .task(id: panel) {
            guard panel != displayedPanel else {
                // A rapid A→B→A cancels B's task after it may have faded A out.
                withAnimation(.easeOut(duration: 0.12)) { contentVisible = true }
                return
            }
            if !reduceMotion {
                withAnimation(.easeOut(duration: 0.09)) { contentVisible = false }
                do { try await Task.sleep(nanoseconds: 90_000_000) }
                catch { return }
                guard !Task.isCancelled else { return }
            }
            // Replace identities with no transition, so old/new text never crossfades.
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) { displayedPanel = panel }
            withAnimation(.easeOut(duration: 0.12)) { contentVisible = true }
        }
    }
}

private struct WindowFullscreenObserver: NSViewRepresentable {
    @Binding var isFullscreen: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        DispatchQueue.main.async { [weak view] in
            context.coordinator.attach(to: view?.window, binding: $isFullscreen)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.attach(to: nsView.window, binding: $isFullscreen)
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.detach()
    }

    final class Coordinator {
        private weak var window: NSWindow?
        private var observers: [NSObjectProtocol] = []
        private var binding: Binding<Bool>?

        func attach(to window: NSWindow?, binding: Binding<Bool>) {
            guard let window else {
                self.binding = binding
                return
            }

            self.binding = binding
            guard self.window !== window else { return }

            detach()
            self.window = window
            self.binding = binding
            binding.wrappedValue = window.styleMask.contains(.fullScreen)

            let center = NotificationCenter.default
            observers = [
                center.addObserver(forName: NSWindow.didEnterFullScreenNotification, object: window, queue: .main) { [weak self] _ in
                    self?.binding?.wrappedValue = true
                },
                center.addObserver(forName: NSWindow.didExitFullScreenNotification, object: window, queue: .main) { [weak self] _ in
                    self?.binding?.wrappedValue = false
                }
            ]
        }

        func detach() {
            observers.forEach { NotificationCenter.default.removeObserver($0) }
            observers.removeAll()
            window = nil
            binding = nil
        }

        deinit {
            observers.forEach { NotificationCenter.default.removeObserver($0) }
        }
    }
}

private struct DockButtonFace: View {
    @Environment(\.isEnabled) private var enabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let icon: String
    let title: String
    var active = false
    var recording = false
    @State private var hovered = false

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium))
                .frame(height: 20)
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(recording ? Color.white : active ? Color(hex: 0x35200c) : Color(hex: 0xeae1d8))
        .frame(width: 65, height: 50)
        .background(recording ? Color(hex: 0xb73328) : active ? Color(hex: 0xf2a340)
                    : Color.white.opacity(hovered && enabled ? 0.11 : 0), in: RoundedRectangle(cornerRadius: 13))
        .contentShape(Rectangle())
        .opacity(enabled ? 1 : 0.48)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovered)
        .onHover { hovered = $0 }
    }
}

private struct AmberActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Color(hex: 0x26190f))
            .padding(.horizontal, 15)
            .padding(.vertical, 9)
            .background(Color(hex: 0xef982c), in: Capsule())
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

private extension Color {
    init(hex: UInt) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 8) & 0xff) / 255,
            blue: Double(hex & 0xff) / 255,
            opacity: 1
        )
    }
}
