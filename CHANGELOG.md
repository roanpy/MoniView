# Changelog

## Unreleased / 未发布
- Keep 20→60 Flow playback on cadence across jittery repeated high-rate captures and reserve one refresh when establishing the three-phase clock. / 高频重复采样下，20→60 光流插帧容忍采集时间戳抖动，建立三倍插帧节奏时增加一次刷新余量。
- Preserve short pauses and cap the final processed frame when window recording stops immediately after motion resumes. / 窗口录制保留短暂停顿，避免画面恢复后立即停止时末帧时长翻倍。
- Fix missing and overlong still-window recording tails, reject stale first-frame dimensions and release retained pictures on completion. / 修复静止窗口录制末尾缺失或时长翻倍，阻止尺寸不符的首帧设置录制起点，结束时释放画面缓冲。
- Cache the rolling presentation P95 and skip redundant cadence checks for scheduled interpolation phases. / 缓存上屏间隔 P95，减少已排程插帧的重复帧率检查。
- Reuse preview cost statistics, coalesce frame timeout checks and prevent retired views from overwriting recovery status. / 复用预览耗时统计，合并上屏超时检查，避免旧预览层覆盖恢复提示。
- Stabilize 20→60 Flow presentation with repeated input, skip duplicate draws before drawable acquisition and preserve real timestamps for motion and gap checks. / 改善重复采样下的 20→60 光流上屏节奏，提前跳过重复画面，保留真实时间戳判断运动和断帧。
- Add per-input access checks and optional folder testing. Improve Flow Beta pan tracking and protection of fixed HUD strokes, with a content-cadence suggestion for repeated input. / 新增按输入分类的权限检查和可选保存目录测试。光流 Beta 加强平移跟踪和固定准星保护，采集含重复帧时可提示跟随内容帧率。
- Add labeled preview controls, panel shortcuts and source recovery actions. Separate incoming, presented source, generated and output rates. Keep window recording available after rapid source changes. / 预览工具栏增加文字、面板快捷键和来源恢复操作。分开显示采集、上屏源帧、生成和输出帧率。修复快速切换来源后窗口无法录制的问题。
- Separate window sampling cadence from interpolation content cadence, admit repeated high-rate samples only with current-stream evidence and matching unique PTS endpoints, and stabilize diagnostic rates against a fixed reference. Keep the displayed endpoint and adjacent history atomic, carry the newest consecutive exact-content pair from the bounded input worker, and stabilize the 2×/3× choice with bounded medians while still honouring the measured pair deadline. Add a real ScreenCaptureKit → production-preview regression for 20→60, including startup recovery, static/resume and source restart. Runtime evidence and known limitations are recorded in `docs/LOCAL_VALIDATION.md`. / 分开窗口采样率与插帧内容帧率，高采样重复内容须有当前来源证据和匹配的唯一端点 PTS，诊断帧率按固定参考稳定判定。端点与相邻历史改为同锁读取，由既有输入线程携带最新连续真实内容对；2×/3×选择使用有界中位数稳定判定，仍受实测帧对期限约束。新增真实 ScreenCaptureKit 到正式预览的 20→60 回归，覆盖启动恢复、静止恢复与来源重启，实测证据及边界见 `docs/LOCAL_VALIDATION.md`。
- Share one FlowBlend input conversion, luma pyramid and bidirectional flow per 3× source pair, and give each queued phase a standalone output texture owned by its CIImage so pooled resources cannot overwrite it before consumption. The 2× path keeps its single-factor pooled output; a multi-phase lifetime probe now guards the queued texture. / 3× 帧对共享一次光流输入转换、亮度金字塔与双向光流，排队相位使用由 CIImage 持有的独立输出纹理，避免池化资源在消费前被覆盖；2× 保持单因子池化输出，并新增多相位生命周期探针。
- Harden recording and preview scheduling: require strictly increasing video PTS and matching frame sizes, prime idle window recordings from the cached picture at the host-clock start and close an idle tail at stop, bind device ingest to the current input token while refusing a stale device task that no longer owns a window source, reconnect after camera permission is granted, clamp invalid diagnostics values, retain Core Image interpolation inputs through GPU completion, hold each blank draw's presentation token until its own callback or failure, keep a per-token watchdog and deadline+0.25 s recovery check across stream switches, and wake the latest state after completion, grant occluded presentations a visibility grace period, use the capture long edge for native midpoint scaling and stop dedup gaps from contaminating the midpoint cadence evidence. / 加固录制与预览调度：视频 PTS 严格递增且尺寸匹配，静止窗口只用缓存画面、以主机时钟起点启动并在停止时补齐空闲尾帧，设备投递绑定当前输入 token 且拒绝已失去窗口来源的旧设备任务，授权后自动重连，诊断非法值写 0，Core Image 插帧输入保活到 GPU 完成，清屏绘制计入呈现限额，遮挡恢复给予宽限，中间帧原生放大按采集长边计算，去重间隙不再污染中间帧节奏证据。
- Run generated midpoints through the same spatial enlargement as source frames on every tier except Low, apply enhancement sharpening after the final fit instead of before it, and demote a midpoint to the cheap resize while a tier keeps missing its pair period instead of dropping pairs. Measured on the M5 Max at Match Display with a 1080p source: the extra pass costs about 1 ms per pair, High and Flow both held 30 FPS content at 60 FPS output with 7/7 acceptance windows and 16.67 ms presentation P95; Low keeps its cheaper path. / 除低档外，中间帧与原帧使用同一空间放大；增强锐化改为在最终适配之后执行；某档帧对持续超期时，中间帧先退回廉价缩放，避免直接丢帧。本机 M5 Max、匹配屏幕、1080p 源实测：每帧对约多 1 毫秒，高清晰档与光流档都把 30 帧内容稳定到 60 FPS 输出，验收窗口 7/7，呈现间隔 P95 16.67 毫秒；低档保持较省路径。
- Preserve the selected source-frame enlargement target during interpolation overload; remove the persistent 1.25×/native fallback that could disable MetalFX at Match Display. Keep the existing viewport bound and midpoint budget/deadline guards; add target-size regression probes and processing-size diagnostics. / 插帧超预算时保留原始帧所选放大目标，取消会让匹配屏幕退到1.25倍／原始尺寸、停用MetalFX的持续回退；保留可见区域限制及中间帧预算／期限保护，补尺寸回归与实际处理尺寸诊断。
- Require an explicit Mac-window choice after launch or source loss; do not restore temporary window-server IDs or silently capture another app after refresh. Decode multiline source escapes in the localization audit and check literal backslashes/quotes separately. / 启动与源丢失后明确选择 Mac 窗口，不恢复临时窗口ID或在刷新后悄悄换采其他应用；本地化检查正确解析源码多行转义，并分别检查字面反斜杠与引号。
- Add an opt-in fitted-window preview candidate for ordinary same-display Mac windows. Reuse the existing preview/stream, pass mouse events to the source, restore controls through menu bar/Dock, track geometry and withdraw on source loss, overlapping windows or workspace changes. Resize the existing stream with recording excluded; runtime acceptance is pending preparation-bundle recording access. / 新增同屏普通 Mac 窗口实验贴合预览候选：复用预览与采集流，鼠标穿透，菜单栏／Dock 返回，跟随几何变化并在源丢失、窗口覆盖或工作区变化时撤回；同流更新尺寸并与录制互斥，准备包录屏访问尚待解决，实测未验收。
- Prepare the Mac App Store source path without distribution signing: request camera permission only for a selected input, expose bilingual offline setup/support, resolve diagnostics through Foundation’s user Library, and stage resources with `MONIVIEW_PREPARE_ONLY=1` separately from installed builds. Add bilingual metadata/reviewer drafts; sandbox runtime, contacts, screenshots and submission remain pending. / 完成非签名商店准备：选中视频输入才请求摄像头权限，双语离线指南／反馈入口，Foundation 定位诊断目录，独立准备包与双语文案／审核草稿；沙盒实测、联系方式、截图和提交尚待完成。
- Close the remaining source-switch and status gaps: every way of entering the window source clears the previous picture and its pair readout before enumerating, an empty list or an enumeration error keeps its reason, a frame that arrives after its source was replaced is withdrawn and the pending clear is re-armed, a blank draw is only consumed once its encoder exists and is retried or handed to the existing presentation recovery when it fails, and recent generated-frame evidence is bound to the current stream and configuration so a late callback from an older engine cannot describe a new source as running. / 收尾来源切换与状态缺口：进入窗口来源的任何路径都先清掉旧画面与旧配对读数再枚举，空列表或枚举失败保留原因，来源已被替换后到达的帧会被撤销并重新挂起清屏请求，清屏只在编码器创建成功后才算消费、失败会重试或交给既有呈现恢复，生成帧证据绑定当前流与配置，旧引擎迟到的回调不能把新来源描述成运行中。
- Publish a window source as running only once its first picture arrives, blank the previous source's picture while a new source has none, report a silent window as having no picture instead of a working capture, and stop offering system chrome (wallpaper, Dock, menu bar, window manager) as a source. A window enumeration failure now keeps its reason. A caption can no longer stay on a preparation label while generated frames keep presenting, and the display refresh rate is resolved the same way in the display link and the interpolation configuration instead of resetting the interpolation session on every tick. / 窗口来源在首帧到达后才发布运行；新来源没有画面时清掉上一来源画面，静默窗口如实报告“没有画面”而不是可用的采集；不再把系统外壳（墙纸、Dock、菜单栏、窗口管理器）列为来源；窗口枚举失败保留原因。有生成帧持续上屏时标题不再停在准备状态；显示刷新率在显示链路与插帧配置中按同一方式解析，不再每个 tick 重置插帧会话。
- Presets apply one complete, predictable combination instead of inheriting the previous switch state: Smoothness and Quality enable enhancement, their interpolation engine and force attempts. Smoothness defaults to capture cadence and Quality follows content; Native enhancement turns interpolation off. Manual edits still show custom. / 预设改为一次应用完整组合，不再继承上次开关：流畅／画质开启增强、对应引擎插帧与强制尝试。流畅默认按采集节奏处理，画质默认跟随内容帧率；原生增强关闭插帧，手动修改显示自定义。
- Keep the actual interpolated-pair readout readable across ordinary native fallbacks: a successful pair stays visible for a bounded 1.25 s window, while disabling interpolation, switching source, engine or settings, and GPU errors clear it immediately. / 实际插帧配对读数在普通原始帧回退之间保留1.25秒窗口，关闭插帧、切换来源／引擎／设置及GPU错误仍立即清除。
- Keep capture sampling independent of content-follow interpolation; show device-dependent 3–4 shortcuts plus Auto and preserve complete advertised options. / 采集采样与内容跟随插帧分开；显示按设备变化的3–4个快捷档加自动，完整下拉保留所有已列出的受支持档位。
- Measure content on a bounded input observer using complete change intervals, reject gaps and stale/static readings, and show actual interpolation pairing separately from estimates. / 有界输入观察器按完整变化间隔估率，剔除缺帧与过期／静止读数；实际插帧配对与估计分开显示。
- Increase Smooth/Quality strength to 0.55/0.80; add Native enhancement at 1.00 with display-size scaling and interpolation off. Existing manual settings remain saved. / 流畅／画质强度提高到0.55／0.80；新增原生增强1.00、匹配屏幕、关闭插帧，保留既有手动设置。
- Add a Mac window as a video source through ScreenCaptureKit, chosen in settings; frames use the same handoff as the capture device, so preview, colour, enhancement, interpolation, duplicate detection and recording need no source-specific paths. / 新增本机 Mac 窗口作为画面来源（ScreenCaptureKit），在设置中选择；帧走与采集卡相同的投递入口，预览、色彩、增强、插帧、重复帧检测与录制均直接复用。
- Fix a crash: a helper called from the picture observer wrote back into the same struct, recursing about 17400 frames deep before the stack ran out. / 修复崩溃：图像观察器调用的辅助方法写回同一结构体，递归约 17400 层后栈溢出。
- Measure content cadence without counting the capture device own encoding noise as new frames; the inference-skip decision keeps the exact comparison. A 30 FPS game in a 60 Hz signal measured 37.5 to 45 FPS before, and now reads 30. Tolerant and exact judgements keep separate caches, and PTS recovery requires exact evidence. / 内容节奏测量不再把采集设备自身的编码噪声当作新帧；跳过推理仍用严格比较。60 Hz 信号里的 30 FPS 游戏此前测出 37.5–45，现为 30。宽容与严格判定使用独立缓存，PTS 恢复要求严格证据。
- Interpolation is a switch rather than an off/2x selector: the renderer picks the smallest step that lifts the measured content rate to 60 inside the panel refresh limit. The Flow tier can add a second midpoint for content below 25 FPS. / 插帧改为开关而非关闭／2× 选择：渲染器在屏幕刷新率先限内选择能把实测内容帧率提升到 60 的最小步长；光流档可为低于 25 FPS 的内容补第二个中点。
- Fix the flow tier being gated on Apple VideoToolbox probe, a half-cleared cost history that sustained its own cooldown, midpoints paying for a full spatial enlargement, a signal-rate target shown as the content target, and a picked-option failure after switching interpolation off twice. / 修复光流档被 Apple VideoToolbox 探测门控、只清一半的成本历史导致自维持冷却、中点承担完整空间放大、以信号帧率冒充内容目标，以及重复关闭插帧后无法重开。
- Keep colour edits out of the interpolation schedule, stop panels mixing on a switch, surface audio on the settings layer, and keep every capture rate reachable in one row. / 色彩调整不再影响插帧排程，面板切换不再叠加，声音提到设置首层，帧率档位全部可选。
- Hold the temporal step to what the measured pair period can present: the step came from a tolerant cadence estimate while the period comes from PTS, so capture noise reading a 60 Hz pair as 20 FPS content asked for three presentations where the display had room for two. / 倍率按实测帧对周期收敛：倍率来自宽容节奏估算、周期来自 PTS，采集噪声把 60 Hz 帧对读成 20 FPS 时会多要一次呈现，超出显示器余量。
  - That first version could drop a frame entirely: when the period held fewer than two presentations the pair bailed out of the draw without presenting anything, which froze 60 FPS content on a 60 Hz panel. The period now decides whether a midpoint fits at all, and a period with no room presents the source natively. / 初版会整帧丢弃：周期容纳不下两次呈现时该帧不呈现任何画面，60 FPS 内容在 60 Hz 屏上会冻结。现由实测周期决定是否放得下中点，放不下就原生呈现。
  - Clear the published step when the engine, the switch or the display changes: a Flow 3× reading stayed on the panel after switching to a tier that only declares 2×, and the local fallback claimed a 2× target for content it could not lift. / 引擎、开关或显示器变化时清除已发布的倍率：从光流 3× 切到只声明 2× 的档位后面板会继续显示 3×，本地回退也会给升不上去的内容标出 2× 目标。
- Fix `Scripts/test-frame-interpolator-gpu.sh` failing to compile since the interpolation mode moved out of `FrameInterpolator.swift`. / 修复 `Scripts/test-frame-interpolator-gpu.sh` 自插帧模式移出 `FrameInterpolator.swift` 后的编译失败。

- Unify interpolation timing on measured unique-frame cadence: midpoint budget, PTS and endpoint phase follow actual unique-pair PTS intervals (1-3 capture ticks), while independent input monitoring keeps fractional rates end to end; content Follow now controls exact dedup rather than hardware capture changes. / 插帧时序统一到实测唯一帧节奏：预算、PTS 与端点相位按唯一帧实际 PTS 间隔计算；输入测量独立运行并保留分数帧率；内容跟随控制严格去重，不再改变硬件采集档位。
- Add a Flow Beta interpolation tier: the app's own Metal optical-flow blend engine (three-level luma pyramid, sparse bidirectional block match, confidence-gated warp, dissolve fallback). Windowed fixture on the 120 Hz internal display with synthetic 1080p60: 60 source + 60 generated presented per second sustained, pair P95 about 5 ms against a 15 ms pair budget. / 新增光流 Beta 插帧档：自研 Metal 光流混合引擎（三级亮度金字塔、稀疏双向块匹配、置信度门控、淡化回退）。120Hz 内屏窗口夹具合成 1080p60 实测：每秒持续 60 原帧 + 60 生成帧上屏，每对 P95 约 5ms（预算 15ms）。
- Fix stale preview/interpolation state labels when every frame deduplicates, and report a dedicated duplicate-skip state. / 修复全重复画面下预览/插帧状态标签过期问题，增加去重跳过状态。

- Reuse conforming IOSurface interpolation inputs at native working size; reject unspecified/conflicting chroma locations instead of guessing. / 同尺寸插帧直接保活满足条件的 IOSurface 输入；未知或冲突的色度位置继续走转换。
- Include encode-to-completion waits in interpolation budgets without adding elapsed time twice; clear stale running status on deadline fallback. / 插帧预算包含编码至完成回调的等待且不重复累加；呈现期限回退时清除过期运行状态。
- Prune spatial-scaler failure keys periodically and add an optimized spatial/interpolation GPU matrix plus strict visible-window validation. / 周期清理空间放大失败键，新增优化编译的离屏兼容性矩阵与严格可见窗口验收。

- Add experimental, off-by-default Apple GPU midpoint interpolation with adaptive sizing, display-link timing checks, measured budget fallback and bounded presentation recovery. / 新增默认关闭的实验性 Apple GPU 中间帧插帧，支持自适应处理尺寸、显示链路周期核查、预算回退和有界呈现恢复。
- Keep spatial scaling available during interpolation; pause the standalone AI scaler and preserve its preference. Source recording and PNG FPS/dimensions remain unchanged. / 插帧时保留空间放大，暂停独立 AI 超分并保留偏好；源录制与 PNG 帧率、尺寸不变。
- Reduce Smooth midpoint work with fast fallback input resampling and a single final resize; retain original source rendering and Clear quality. Keep the spatial status badge stable and explain the standalone AI pause. / 流畅档采用较轻的回退输入缩放和一次最终缩放，保留原帧渲染与清晰档质量；稳定空间处理标签，并说明独立 AI 暂停状态。

- Fix native AI black output, swapped channels and upside-down rows; retain render resources through GPU completion and wake retries without new frames. / 修复 AI 黑屏、红蓝交换与上下颠倒，保活渲染资源，并让静止输入也能重试。
- Add optional 1080p processing target, separate enhancement-label visibility and hidden-by-default status. / 新增 1080p 处理目标，增强标签独立显示开关，状态默认隐藏。
- Validate precise format priority, non-USB discovery fallback, output pixel formats after negotiation, and rollback a failed audio switch. / 核对精确格式优先级、非 USB 默认选择、协商后像素格式，并回滚失败的音频切换。
- Add native audio fault injection and GPU color/orientation tests; clean up a finished temporary recording on commit failure. / 新增原生录音故障注入与 GPU 色彩方向测试，提交失败时清理临时录制文件。

- Add a media-duration-bounded recording audio FIFO with oldest-first eviction, drop accounting and bounded tail draining. / 录制音频增加按媒体时长限制的 FIFO、丢最旧计数与有界尾音排空。
- Add File > Save Current Frame and Command-S for source-resolution PNG export with current color and sharpening. / 新增文件菜单与 ⌘S 保存当前画面为源分辨率 PNG，包含当前色彩与锐化。
- Add a persistent Always on Top preference for the main preview window. / 新增主预览窗口置顶偏好并持久化。
- Correct AI setup retry scheduling, configuration invalidation and GPU resource ownership; keep unsupported configurations on the spatial fallback. / 修复 AI 初始化重试、配置失效与 GPU 资源生命周期，不支持时保持空间放大回退。
- Make the optional AI path buildable separately from older-toolchain fallback; packaging accepts MONIVIEW_DISABLE_AI=1. / 区分可选 AI 与旧工具链回退构建，打包支持 MONIVIEW_DISABLE_AI=1。
- Measure completion before the final main-thread hop, deduplicate frame statistics, and redraw when display/backing properties change. / 在最后一次主线程跳转前计时、按采集帧去重统计，换屏或绘制缩放变化时重绘。
- Correct fractional-rate selection, actual buffer-format labels, localized engine names and long-edge/display wording. / 修正分数帧率选中状态、实际缓冲格式、引擎本地化和长边/屏幕说明。
- Synchronize capture configuration revisions and reject superseded format-error callbacks. / 同步采集配置代次并拦截过期格式错误回调。
- Add executable pure Swift regression tests and a hardware-validation/local-AI handoff guide; no new hardware benchmark is claimed. / 增加可执行纯 Swift 回归测试与真机验收/本地 AI 接手说明，不声称新增硬件基准结果。
- Fix AI super-resolution never engaging: the frame pool forced BGRA while the system scaler only accepts bi-planar YUV at supported sizes, so setup always fell back to MetalFX; frames now convert through a private BGRA intermediate and a Metal compute kernel to video-range BT.709 420v. / 修复 AI 超分始终不生效：缓冲池强制 BGRA，而系统超分在支持尺寸内仅接受双平面 YUV，导致始终回退 MetalFX；现经私有 BGRA 中间纹理与 Metal 计算内核转换为视频范围 BT.709 420v。
- Fix resolution/format selection not taking effect: writing output videoSettings renegotiates the capture session and reverts the device format, and starting the session re-selects the preset format; output settings are now written only when the pixel format changes and before selecting the format, and the chosen format is re-asserted after the session starts. / 修复分辨率/格式切换不生效：写输出 videoSettings 会触发会话重新协商并回退设备格式，且启动会话时按预设重选格式；现仅在像素格式变化时写输出设置并先于选定格式写入，会话启动后重新应用所选格式。

- Optional AI super-resolution upscaling via Apple's low-latency ML scaler on macOS 26+, with MetalFX fallback while the model loads. / macOS 26+ 可选 AI 超分放大（Apple 低延迟机器学习超分），模型加载期间自动回退 MetalFX。
- Align enhancement switches with the panel's right edge; simplify their labels. / 画质面板开关统一右对齐，简化说明。
- Dismiss a successful recording notification after five seconds. Errors and dropped-sample warnings stay visible. / 录制成功提示五秒后消失，错误和丢样本警告保留。

### Fixed

- Redraw is no longer skipped when a settings change, resize, or aspect change arrives while the GPU is still presenting the previous frame; a failed command buffer also requests a redraw instead of freezing on the old image.
- The preview redraws once the window becomes visible again or is un-minimized, even if no new frame arrives.
- The Metal drawable now uses the same color space as the renderer, avoiding a color shift on wide-gamut or color-managed displays.
- A 2K/4K target is now applied to the source's long edge, so portrait signals are no longer over-scaled and 16:9 behavior is unchanged.
- Changing capture devices clears the previous device's format list immediately, so a stale format index can no longer be applied to the new device.
- A failed device switch no longer leaves the device name and resolution showing the previous device; the UI now matches the session state.
- Disconnecting the last capture device also clears the pixel format and frame-rate state.
- An audio-permission callback, or an audio device change, no longer reconfigures the capture session during a recording; the change is applied after the recording finishes.
- Granting camera access in System Settings now clears the denied state when the app becomes active, without a relaunch.

### Changed

- The build workflow is manual-only and no longer runs on push or pull request.

### 修复

- GPU 仍在呈现上一帧时，设置、尺寸或画面比例变化不再丢失重绘；命令缓冲失败时也会请求重绘，不会停在旧画面。
- 窗口重新可见或取消最小化后会补一次重绘，即使没有新帧到达。
- Metal drawable 与渲染使用相同色彩空间，避免宽色域或色彩管理显示器上的偏色。
- 2K/4K 目标改为按源画面长边计算，竖屏信号不再被过度放大，16:9 行为不变。
- 切换采集设备时立即清空上一台设备的格式列表，旧格式索引不会再被应用到新设备。
- 切换设备失败后，界面不再残留上一台设备的名称和分辨率，状态与 session 保持一致。
- 断开最后一个采集设备时，一并重置像素格式与帧率状态。
- 音频权限回调或音频设备切换不再在录制期间改动采集 session，改为录制结束后应用。
- 在系统设置中授予摄像头权限后，应用恢复活跃时即清除拒绝状态，无需重启。

### 变更

- 构建 workflow 改为仅手动触发，不再在 push 或 PR 时运行。

## Unreleased (2)

- The preview redraw is now deduplicated against the last submitted draw and re-checked on the main thread when the GPU finishes, so a state change made while the GPU was busy, a restored window, or a failed command buffer all end in a correct redraw without busy retrying.
- Video device switching and format changes carry a configuration generation; a result from a superseded switch can no longer publish stale device state or apply another device's format index. A failed switch now leaves the session and the UI in one consistent state.
- Recording writes to a unique temporary file beside the destination and moves it into place only after the writer finishes, so choosing "Replace" in the save panel now works and an existing recording is never truncated by a failed attempt.
- The recording color path is fixed when recording starts. A shortage of processing resources now fails the recording instead of silently writing unprocessed frames that were still tagged as BT.709.
- The info card reports the actual processed size next to the selected target, so a 2K/4K target is no longer mistaken for that output size. In low latency mode the target is a cap bounded by the visible size, and 2K and 4K can resolve to the same processing size.

### 变更（二）

- 预览重绘改为按最近一次已提交的绘制去重，并在 GPU 完成时回到主线程重新判断，因此 GPU 忙时的设置变更、窗口恢复、命令缓冲失败都会最终得到一次正确重绘，且不会空转重试。
- 视频设备切换与格式修改带有配置代次，被取代的切换结果不再发布过期设备状态，也不会把别的设备的格式索引应用过来；切换失败后 session 与界面状态保持一致。
- 录制改为先写入目标同目录的唯一临时文件，writer 成功完成后再移动就位。保存面板选择替换现在可正常工作，录制失败也不会截断已有文件。
- 录制开始时固定色彩处理路径。处理资源不足时录制会明确失败，不再静默写入未处理却仍标记 BT.709 的画面。
- 信息卡在所选目标旁显示实际处理尺寸，避免把 2K/4K 目标误认为实际输出尺寸。低延迟模式下目标是受可见尺寸限制的上限，2K 与 4K 可能得到相同处理尺寸。

### Added

- Color sliders, the monitoring volume slider, and the audio level meter expose accessibility labels and values.
- `Scripts/build-app.sh` accepts version, build, architecture, signing identity, and entitlement overrides, verifies the signed bundle, checks bundled resources, and reports the produced architecture and version.

### Changed

- The privacy statement no longer claims both permissions are mandatory: camera access is required for video, and microphone access is only needed to monitor or record audio.

### 新增

- 色彩滑块、监听音量滑块与电平条补充了辅助功能标签和取值。
- `Scripts/build-app.sh` 支持版本、构建号、架构、签名身份与 entitlements 覆盖参数，并校验签名产物、检查打包资源、输出实际架构与版本。

### 变更（三）

- 隐私说明不再声称两项权限都是必需：视频需要摄像头权限，只有监听或录制声音时才需要麦克风权限。

## v0.2.0 — English

First public release. This is an ad-hoc signed local build; it is not on the Mac App Store.

### Added

- Native macOS UVC (HDMI capture card) preview built on SwiftUI, AVFoundation, Metal, and Core Image, with no third-party runtime dependencies.
- Device-reported format enumeration, including discrete steps and fractional rates such as 29.97 and 59.94 FPS.
- Audio monitoring of the capture card's input with a level meter.
- Recording to H.264 video with AAC audio in a `.mov` file.
- Color controls (brightness, contrast, saturation, vibrance, highlight recovery) and sharpening.
- GPU spatial scaling with MetalFX and a Lanczos fallback; targets are original, 2K, and 4K.
- Aspect modes: fit, fill, and stretch, plus native full screen.
- A local diagnostics snapshot at `~/Library/Logs/MoniView/diagnostics.json`.
- A bundled privacy manifest (`Resources/PrivacyInfo.xcprivacy`).
- Interface follows the system language: English or Simplified Chinese.
- Preview rendering pauses while the window is minimized or fully occluded; capture, recording, and audio monitoring continue.

### Changed

- Recording includes the selected color adjustments and sharpening at the original resolution by default; GPU scaling and the on-screen UI are never written to file. A settings toggle saves the untouched source instead.
- The brief status line (device, buffer resolution, FPS) sits centered along the top in window mode and moves to the top left in full screen; the detailed info card hides it while open.
- H.264 encoding uses the system encoder through AVFoundation; a hardware encoder is not guaranteed.

### Fixed

- The video connection frame duration follows the device, so a device set to 60 FPS is not left with a 20 FPS connection.
- When the resolution changes and the current frame rate is unsupported, the highest rate of the new format is used.

## v0.2.0 — 简体中文

首个公开发布版本。这是 ad-hoc 签名的本机构建，未上架 Mac App Store。

### 新增

- 基于 SwiftUI、AVFoundation、Metal 与 Core Image 的原生 macOS UVC（HDMI 采集卡）预览，无第三方运行库。
- 按设备上报的格式枚举分辨率与帧率，支持离散档位和 29.97 / 59.94 等非整数帧率。
- 采集卡音频输入实时监听与电平显示。
- 录制 H.264 视频 + AAC 音频的 `.mov` 文件。
- 色彩调节（亮度、对比度、饱和度、鲜艳度、高光恢复）与锐化。
- MetalFX GPU 空间放大与 Lanczos 回退；放大目标为原始、2K、4K。
- 画面比例：适应画面、填满窗口、拉伸填满；原生全屏。
- 本机诊断快照 `~/Library/Logs/MoniView/diagnostics.json`。
- 打包的隐私清单（`Resources/PrivacyInfo.xcprivacy`）。
- 界面跟随系统语言：简体中文或英文。
- 窗口最小化或被完全遮挡时暂停预览渲染，采集、录制和音频监听继续进行。

### 变更

- 录制默认包含所选色彩调节和原始分辨率的锐化；GPU 放大和界面叠层不写入文件。可在设置中关闭，保存未经处理的原始画面。
- 简要状态条（设备、缓冲分辨率、FPS）窗口模式顶部居中，全屏移到左上；详细画面信息卡打开时隐藏该状态条。
- H.264 编码通过 AVFoundation 使用系统编码器，不保证使用硬件编码器。

### 修复

- 视频连接的帧间隔跟随设备设置，避免设备设为 60 FPS 而连接仍为 20 FPS。
- 切换分辨率时若当前帧率不支持，自动使用新格式的最高档。
