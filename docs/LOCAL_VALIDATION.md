# Native validation / 原生验证记录

## Build 141 · 2026-12-28 · Real-window 20→60 / 真实窗口三倍插帧

- Build 140 reproduced a missed generation floor. In a traced failure two consecutive unique intervals of 64.635 and 37.630 ms were both rejected despite measured rates of 19.999 and 19.639 FPS. The old policy failed the timestamp replay. / 复现了实际内容约 20 FPS 时连续两对被拒的问题。两段合计约 102 毫秒，逐对判断导致少生成四帧。
- At ≥90 Hz with ≥16 strict changes and at least as many exact repeats, fresh 19.5–20.5 FPS evidence can admit unique intervals of 32–68 ms. Motion, capacity and deadlines retain measured timestamps. At ≥100 Hz the three-phase clock reserves one extra refresh on anchoring (about 8.3 ms at 120 Hz). / 新增容差仅用于高频重复采样，保留真实时间戳和断帧保护。只在建立或重建节奏时增加余量，未测端到端延迟。
- Timing admission alone missed two of three normal trials on resume. With the extra lead, three development runs passed at steady means of 60.22, 59.99 and 60.04 FPS. / 只改帧对判断仍有恢复波动。加入启动余量后开发版连续三轮通过。真实窗口脚本及验收标准未改。
- All 19 regression scripts passed. Final uninstrumented ScreenCaptureKit fixture (Flow, Force, Follow, MetalFX screen, strength 0.60) passed three consecutive runs, including static, resume and source restart. Steady means were 60.04, 60.16 and 60.23 FPS with 40.14, 40.10 and 40.04 generated FPS. All 21 motion samples reported 16.67 ms P95, with zero out-of-order groups. / 正式代码连续三轮通过，覆盖静止、恢复和重启。21 个运动样本上屏间隔 P95 均为 16.67 毫秒。该结果限于受控 AppKit 窗口，未测外接采集卡、游戏或长时间满载。
- Synthetic 20→60 and 30→60 passed 7/7 each. Strict 60→120 did not pass (116.17, 115.30 FPS). Ignoring occluded runs, a later battery-powered comparison with concurrent GPU load measured 61.20 FPS on Build 140 and 77.20 FPS on Build 141. This does not isolate a performance difference. / 两档合成回归各通过 7/7。120 帧额外压力测试未通过，电池供电且存在其他负载时两版均未达标。本次按真实窗口 20→60 范围交付，已核对安装包、启动和 140 回退包。

## Build 140 · 2026-12-28 · Window stop timing / 窗口录制停止时刻

- The recorder now receives the requested stop time before queue handoff. A window gap longer than one nominal frame gets a final picture when the writer is ready. The session boundary also applies when motion just resumed. / 按停止请求时刻收尾，窗口短暂停顿也可补齐，画面刚恢复时同样限制末帧时长。设备录制沿用原有时间轴。
- Two new tests failed on Build 139. A 0.15 s still clip lasted 0.017 s and a 0.40 s processed clip lasted 0.810 s. Independent H.264 decoding after the fix measured 0.172 s and 0.422 s, each within one nominal frame plus rounding of its measured stop time. / 新增两项回归，修复后独立解码核对总时长，18 个录制场景全部通过。外部采集卡与麦克风未实测。
- 19 regression scripts passed including 26 real-window checks and video-only recording across source switches. Verified the extracted arm64 ZIP against the installed bundle and retained Build 139. / 19 组常规回归通过，含真实窗口检查和切换来源后的纯视频录制。已验证本地安装和启动，保留 139 回退包。
- Additional display stress tests remain mixed. 60→120 measured 114.27 FPS (16/30), then 118.19 FPS (27/30). Of seven real-window trials one passed (57.75 FPS), four missed generation or presentation limits and two missed the input-rate prerequisite. / 额外显示压力测试未全通过。真实窗口 20→60 七轮中一轮通过，四轮生成速率或上屏间隔未达标，另两轮输入偏离 20 FPS。未更改插帧策略，未判定根因。

## Build 139 · 2026-12-28 · Recording boundaries / 录制起止与缓冲释放

- A live first picture previously prevented idle extension. A cached first picture could double the idle interval when the writer inferred its last sample duration. The window writer now bounds the final sample after draining audio. / 实时帧先到也能补齐静止片段，音频排空后限定末帧时长。采集设备不套用窗口时钟。
- Independent MOV decoding on the same synthetic cases before and after the duration fix showed 1.210 → 0.622 s for a 0.6 s cached-first test and 1.010 → 0.522 s for a 0.5 s live-first test. The final sample spans about 16.7 ms. / 两种起录顺序均核对了文件总时长和帧时间戳，解码样本使用合成输入。
- 16 writer scenarios include processed and source frames, synthetic audio, cached and live size mismatches, and retained-buffer checks. / 16 个录制场景覆盖处理画面、原始画面、合成音频、错误尺寸首帧和缓冲释放。未实测外接采集卡与麦克风。
- Locked or obscured display trials were skipped. Visible retests passed both presentation fault probes, 20→60 and 30→60 (7/7 each) and 60→120 (28/30, 119.07 FPS, P95 8.33 ms). Real ScreenCaptureKit window 20→60 averaged 59.43 FPS. / 锁屏或遮挡不计通过。解锁后两项故障测试和三档显示测试通过。真实窗口为受控测试源，未测游戏输入延迟。
- The system surface disappeared during a discovery test and a static sample failed to settle. A borderless trial yielded only two startup pictures and was discarded. The final fixture refreshes discovery, keeps the titled window on screen here and allows four seconds before the same last-20 signature check. / 测试期间系统窗口失效，静态采样也曾波动。已撤回无边框试验，改用新的窗口列表、屏内位置和四秒稳定时间，保留末 20 帧签名断言。
- All 19 regression scripts passed after the fixture correction, including three consecutive real-window runs (26 checks each) and video-only recording across source switches. Verified installed arm64 Build 139 and rollback Build 138. / 修正测试后 19 组回归通过，真实窗口连续三轮各通过 26 项，来源切换后两次纯视频录制成功。已验证安装、启动和回退包。

## Build 138 · 2026-12-28 · Preview timing / 预览计时

The last 120 presentation intervals keep their original percentile rule. Queued phases reuse their assigned timing. / 保留最近 120 个上屏间隔和原分位数算法，已排程的插帧沿用既定时间。

- 19 regression scripts and both presentation fault probes passed. The cadence suite includes 1,458 new comparisons against the previous algorithm. / 19 组回归和两项上屏故障测试通过，含 1,458 项新增对照。覆盖窗口纯视频录制，未接外部音频或 HDMI 采集卡实测。
- Optimized Swift microbenchmark, 100,000 updates with one P95 read every third update, equal sums. 60.33–61.48 ms before and 7.47–8.32 ms after. / 仅测统计计算，不能换算成整机帧率或输入延迟。
- 1080p60 synthetic input with Flow Beta, MetalFX screen and strength 0.60 on a 120 Hz M5 Max. Both 20→60 and 30→60 passed 7/7 windows. / 两档合成输入均通过全部 7 个采样窗口。
- Strict 60→120 failed twice at 112.47 and 111.80 FPS. A fresh Build 137 control also missed at 114.67 FPS. The final Build 138 trial passed 28/30 windows at 118.63 FPS (59.53 source + 59.10 generated), P95 8.33 ms. / 120 帧前两轮未达标，旧版同参数对照也未通过。最后一轮通过，不能据此认定持续锁定 120 帧或整机提速。
- Real ScreenCaptureKit window 20→60 passed 4/6 runs. The first restart missed the generated rate (33.96 FPS), then a steady P95 hit 33.33 ms. Four consecutive runs passed including resume and restart at steady means of 59.70, 60.31, 60.17 and 60.26 FPS. / 真实测试窗口前两轮分别在重启和稳态未达标，随后四轮连续通过。已验证本地签名、安装内容和启动，保留 137 版回退包。

## Build 137 · 2026-12-27 · Preview overhead and recovery / 预览开销与恢复

Regular presentations share one deadline check per renderer. Blanks keep their independent retry deadlines. A retired view ignores configuration and display changes so it cannot overwrite the recovery status. The new rolling cost window sorts only on writes and preserves the 32-sample limit, six-sample admission, median warm-up and P95 from sample 16. / 普通上屏共用超时检查，清屏保留独立重试。已退出的预览层忽略配置及显示变化。耗时统计按写入更新，保持原采样窗口和判定规则。

- 607 policy checks included 212 comparisons against the previous rolling calculation. A local optimized Swift microbenchmark of 100,000 updates with three statistic reads per update took 71.0–71.7 ms before and 22.6–24.1 ms after, with equal sums. / 策略测试中新增 212 项对照。微基准仅衡量统计开销，不能推算整机帧率、功耗或输入延迟。
- 19 regression scripts passed including 299 Flow image checks, 26 real window capture checks and video-only recording. / 19 组脚本通过，覆盖光流图像、真实窗口采集和无卡纯视频录制。未测外部音频、采集卡或 HDMI 延迟。

- The blank-loss probe exposed a stale “Off” status. After the fix both fault probes passed, including an extra configuration callback to the retired view. / 清屏回调丢失时曾误报关闭。修复后清屏及普通上屏回调丢失测试均通过，已增加旧视图重新配置断言。
- 1080p60 synthetic input, Flow Beta, MetalFX screen, strength 0.60 on a 120 Hz M5 Max. Both 20→60 and 30→60 passed 7/7 windows. After excluding occluded trials the strict 60→120 retest passed 28/30 windows at 119.07 FPS, P95 8.33 ms. / 合成输入两档各通过 7/7。遮挡样本未计通过，120 帧复测平均 119.07 FPS，两个窗口未达标。
- Real window 20→60 passed five of six runs on the final binary. One steady sample produced 35.77 generated FPS against a minimum of 36. The final three runs passed steady, static/resume and restart at steady means of 60.03, 60.10 and 60.12 FPS. / 最终版本六轮真实测试窗口通过五轮。一次生成速率低于门槛，最后三轮连续通过。已保留 136 版回退包并验证 137 版安装和启动。

## Build 136 · 2026-12-27 · 20→60 pacing / 三倍插帧节奏

The build 135 window fixture could still pass, but a single lost update could push the measured cadence below 19.5 FPS for a second. Repeated captures competed for drawables with future presentations. Raw pair jitter also reached the presentation clock. One restart had no fresh capture for 847 ms. The cause of that individual pause remains unconfirmed. / 135 版可间歇通过。漏一次更新会让一秒估算跌出准入范围，重复采样提前占用显示缓冲，帧对时间波动也会传给上屏调度。曾观察到重启后 847 毫秒无新输入，单次停顿的原因未完全确定。

Build 136 checks exact repeats before acquiring a drawable, reserves compositor capacity for low-rate Flow, and allows seven capture surfaces above 60.25 Hz. See [pacing rules](FRAME_INTERPOLATION.md). / 136 版提前检查重复画面，低帧率光流为合成器预留缓冲，高刷新窗口采集增加两个缓冲位置。

- Apple M5 Max, 120 Hz, Flow Beta, Force, Follow, MetalFX screen, 0.60. Three consecutive real ScreenCaptureKit fixture runs passed without changing thresholds. Steady means were 59.94, 60.30 and 60.10 FPS. Each passed static/resume and restart with one permitted startup rebuild and none during measurement. / 连续三轮真实测试窗口均通过稳态、静止恢复和来源重启。各轮采样期间均未重建预览。
- Synthetic 1080p60 at 1512 × 850 pt passed 20→60 and 30→60 in 7/7 windows each. The 3× test observed 139 complete pairs, P95 16.67 ms and MetalFX on all seven source windows. / 合成输入两档各通过 7/7 窗口，三倍插帧上屏间隔 P95 为 16.67 毫秒。
- Release packaging, local signature verification and 19 regression scripts passed, including 299 Flow image checks, 26 native capture checks and video-only recording. / 发布包、本地签名和 19 组测试通过，未接采集卡，未验证外部音频或 HDMI 游戏延迟。

The first large-window pass skipped 3× due to occlusion, missed one 2× status sample and measured 106.70 FPS (14/30) at 60→120 during concurrent compilation. The serial rerun passed all three gates, including 117.90 FPS (27/30) at 60→120. / 首轮大窗口测试遇遮挡、一次状态缺样和并发编译时的吞吐下降。按原门槛复测通过，不能保证高负载下持续满帧。已备份 135 版，安装并启动 136 版。

## Build 135 · 2026-12-27 · Game interpolation and access checks / 游戏插帧与权限检查

Local release candidate on Apple M5 Max, 120 Hz. Release build and local signature verification passed. No capture card was connected. / 本地候选包已通过发布构建和本地签名校验，未接采集卡。

| Check / 检查 | Observed result / 实测结果 |
|---|---|
| Flow Beta · GPU | 299/299 image checks. On a synthetic 36 px pan with a fixed reticle and bar, mean absolute RGB error on the overlay fell from 21.57–22.53 to 0.24–0.52 at phases ⅓, ½ and ⅔. / 合成平移中固定准星和血条的三相位误差均下降，不能据此推断实机游戏画质。 |
| 30→60 · Follow on / 跟随开 | 1080p60 synthetic input with repeated frames. 7/7 windows, 209 complete pairs, 30.00 source + 30.00 generated FPS, interval P95 25 ms. Full-quality midpoint check passed. / 合成重复帧输入，稳态全质量中间帧检查通过。 |
| 20→60 · ScreenCaptureKit | Real AppKit test window, 3× Flow. Steady output 59.90, 60.12 and 60.13 FPS, mean 60.05 FPS, interval P95 25 ms. Static/resume and source restart passed. / 真实测试窗口三倍插帧通过静止恢复和来源重启检查。 |
| 60→120 · Follow off / 跟随关 | 1080p60 synthetic input, 28/30 strict windows. Mean 59.63 source + 59.30 generated = 118.93 FPS. Interval P95 8.33 ms. Adaptive lower-cost processing observed on generated frames. / 合成输入，两个采样窗口未达标，生成帧触发过自适应降耗。 |
| Access / 权限 | Isolated English and Simplified Chinese app copies passed folder selection, writable check, retest, clear and Esc back. No probe files remained. 47 control checks and 338 localized keys per language passed. / 中英文隔离副本均通过选目录、可写、复测、清除和返回。未修改系统授权，未验收拖入系统设置。 |

The synthetic display tests used a 1512 × 850 pt window, low latency, forced Flow, MetalFX screen target and strength 0.60. The three display fixtures ran serially after compilation with the same acceptance thresholds. Earlier runs under heavy load missed all three gates (30→60 fell back to cheaper midpoints, the window sample reached 48.97 FPS, and 60→120 averaged 84.43 FPS with 0/30 strict windows). Sustained performance depends on available resources. / 大窗口合成测试使用低延迟、强制光流、MetalFX 匹配屏幕和 0.60 强度。早先高负载下三项均未达标，预编译后按原门槛串行复测通过。不能保证持续满帧。

The no-card recording fixture stopped once during window selection, then passed unchanged. It now waits for ScreenCaptureKit to publish the test window before manager startup. Both subsequent video-only runs passed H.264 inspection, rapid source changes and a second recording without opening a camera. / 无卡录制测试曾在选窗时中断，原样复跑通过。补上测试窗口就绪检查后，连续两次通过纯视频录制、快速切换和再次录制。外部音频、HDMI 和操作延迟仍需实机验证。

## Window sampling versus content cadence — 2026-10-22–23 / 窗口采样与内容节奏

Baseline `ad3b604` (installed build 132); implementation by DeepSeek V4.1, independent review and runtime acceptance by the main agent. No capture card was connected. See the [bounded implementation plan and Apple references](WINDOW_CADENCE_PLAN.md). / 基线为 `ad3b604`（已安装132版）；DeepSeek V4.1实施，主代理独立审阅并运行验收。未连接采集卡；范围及Apple官方依据见[实施计划](WINDOW_CADENCE_PLAN.md)。

**Changes / 修改.** Sampling accepts 10–240 Hz independently of the supported content range. High sampling and long repeated pairs require fresh, causal, same-epoch evidence plus matching unique-endpoint PTS. A bounded median tolerates sparse delivery outliers without accepting a mixed clock. Exact-repeat evidence supplements weak-motion detection inside the existing input worker; that worker retains the newest consecutive unique pair so a queued 3× phase cannot hide the next real content update. Endpoint and adjacent history are taken atomically, avoiding a 120 Hz producer/reader race. Bounded medians of pair periods and content estimates keep 2×/3× selection stable across display-boundary jitter, while the actual pair period still controls its deadline. Diagnostic rates normalize only near standard rates and accumulate stability against a fixed reference. Presets, enhancement strength, optical-flow shaders and source-frame MetalFX sizing are unchanged. / 采样范围与内容处理范围分离；高采样及较长重复周期须有新鲜、因果正确、同代际证据和匹配的唯一端点PTS。有界中位数容忍少量投递异常而不接受混合时钟；既有输入线程独立记录严格重复证据，补足弱运动检测，并保留最新连续真实内容对，避免排队三倍相位掩盖下一张真实更新。端点与相邻历史改为同锁读取，消除120 Hz生产者／读者竞态。帧对周期与内容估计均使用有界中位数，使2×/3×选择在显示边界抖动下保持稳定；实际帧对周期仍决定期限。诊断仅在标准帧率附近归一化，并以固定参考累计稳定性。预设、增强强度、光流着色器及原帧MetalFX目标均未修改。

| Check / 检查 | Observed result / 实测结果 |
| --- | --- |
| Unchanged build 132, 20 FPS content in 120 Hz synthetic sampling / 原132版对照 | FAIL: 20 source + 0 generated; the same unchanged image sequence was used for the candidate. / 原帧20、生成0，候选沿用同一图像序列。 |
| Release and CPU / 发布构建及CPU | PASS: release build, ten CPU policy/localization scripts and Metal cache checks. Content policy 83, interpolation policy 395, input cadence 2020 checks; recorder fault-injection scenarios also passed. / 构建、十项CPU策略及翻译、Metal缓存与录制故障注入通过。 |
| Five production GPU suites / 五项正式GPU链路 | PASS: Flow image checks 293/293, AI five recovery/render checks, frame interpolation, ten supported sequential VT→MetalFX combinations, and MetalFX cache/lifetime checks. / 图像、恢复、插帧、组合及缓存生命周期检查通过。 |
| 20-in-60, Follow + Flow 3× + force + screen target 0.60 / 60Hz采样中的20帧内容 | PASS: 7/7 steady windows, 20.00 source + 40.00 generated = 60.00 FPS, 139 complete pairs, P95 25.00 ms. Activity: 120 samples, missing/mismatch 0. Source MetalFX 3024×1701 verified in all seven windows. / 原帧目标尺寸全程保留。 |
| 20-in-120, same settings / 120Hz采样，同配置 | PASS: 7/7 steady windows, 20.00 source + 40.00 generated = 60.00 FPS, 139 complete pairs, P95 25.00 ms. Activity: 120 samples, missing/mismatch 0; source MetalFX size retained in 7/7. / 高采样低内容路径通过。 |
| 30-in-60, engine switch and restart / 引擎切换及重启 | PASS: steady 7/7 and restart 6/6, about 30 source + 30 generated = 60 FPS, P95 16.67 ms, complete pairs 209/179; all 120 activity samples matched. The existing full-quality midpoint recovery assertion passed. / 保留原2×中间帧画质恢复门槛。 |
| Strict 60→120 / 严格120验收 | PASS: 28/30 final windows, 59.23 source + 58.47 generated = 117.70 FPS; mean interval 8.496 ms, P95 8.333 ms. Two transient windows missed the sustained threshold under host load; the strict gate and sample count were unchanged. / 最终30个窗口通过28个；高负载下有两个瞬时窗口未达持续门槛。未调整严格门槛或样本数。 |
| Follow switch / 跟随切换 | PASS: switching the pairing basis preserved engine and force; Follow off reported a 60 FPS basis, 2× and 60 generated FPS in both checked windows. / 配对依据切换正确，保留引擎与强制设置。 |
| Real ScreenCaptureKit window / 真实窗口全链路 | PASS: three steady windows, two static-resume windows and two source-restart windows each presented about 20 source + 40 generated frames. Mean over the three steady samples was 20.30 source + 39.93 generated = 60.23 FPS; all seven samples stayed within the per-window range, bad-order groups were 0, and P95 was 25.00 ms. Startup recovered once within the bound; no rebuild occurred during steady, static, resume or restart. Capture drops were counted rather than relabelled as generated content. / 三个稳态、两个静止恢复及两个来源重启窗口均约20原帧＋40生成帧；三个稳态均值20.30＋39.93＝60.23 FPS，七个窗口均达范围、无乱序组、P95 25.00 ms。启动仅在限额内恢复一次，稳态至重启未再次重建；采集丢弃被如实计数，未当作生成内容。 |

The dedicated 3× gate preserves throughput, activity, phase-order, P95 and queue limits and adds a source-size assertion in every steady window. It allows the existing generated-frame spatial fallback; the old 2× full-midpoint recovery test remains unchanged. Two early candidate runs failed (activity sampling and weak-motion evidence), and an initial 3× run used the inappropriate 2× midpoint-quality assertion; these are retained in local logs rather than counted as passes. / 独立3×门禁保留吞吐、状态、相位、P95及队列限制，逐窗口核验原帧尺寸，允许既有生成帧空间回退；原2×完整中间帧恢复测试原样保留。早期状态采样、弱运动证据失败及误用2×画质断言的日志保留，不计为通过。

**Excluded experimental path / 未启用实验链路.** The separate joint AI spatial+temporal prototype was not accepted: unchanged build 132 failed its moving-centroid readback, while the build-133 probe stopped because the GPU command timestamps were zero/unavailable. The product uses the passing sequential VT→MetalFX path. Neither experimental result was fixed or presented as a passing test. / 独立AI联合空间时序原型未通过验收：原132版失败于运动质心读回，133版探针因 GPU 命令时间戳为零／不可用而停止。产品使用已通过的顺序VT→MetalFX路径；两次实验都未修复，也未当作通过。

Local evidence is in ignored `build/acceptance-133/` (including baseline and failed attempts). A per-window P95 of 25 ms means 20→60 is not perfectly uniform 16.67 ms spacing. No new HDMI, UVC, audio-input, long-run gameplay or subjective image-quality certification is claimed. / 本地忽略目录保存基线、失败与最终日志；20→60的P95为25ms，不能表述为每帧严格16.67ms。本轮不扩展为HDMI、采集卡、音频输入、长时间游戏及主观画质认证。

**Installed / 已安装.** Build 0.2.0 (133) replaced `/Applications/MoniView.app`; strict ad-hoc verification passed, the installed and packaged executable SHA256 both equal `24c5a91a031015f21c94af0755d256e9ace122e88701ef7f4c5ada036b046b03`, and the installed app launched successfully. The replaced bundles are in the user's Trash. / 0.2.0（133）已替换安装到 `/Applications/MoniView.app`；严格临时签名校验通过，包内与已安装可执行文件 SHA256 一致，并成功启动；被替换的旧包位于废纸篓。

## Flow 3× shared analysis — 2026-10-20 / 光流 3× 共享分析

FlowBlend multi-phase pairs now share one input conversion, luma pyramid and pair of bidirectional flow fields; only the per-phase warp runs separately. The first phase uses the pooled output presented by the producing command, while later phases each write a standalone texture owned by their returned CIImage, so a queued phase cannot be recycled into the pool before the command that consumes it. The single-phase 2× path delegates to the same routine with one blend factor and keeps its pooled output. No threshold, sample count or scheduling rule changed. / 光流多相位帧对现在共享一次输入转换、亮度金字塔与双向光流，仅每相位 warp 独立；首相位使用本命令呈现的池化输出，后续相位写入由返回 CIImage 持有的独立纹理，排队相位不会在消费命令之前被池复用。单相位 2× 走同一函数的单因子路径并保留池化输出；未改任何门槛、样本数或调度规则。

`test-flow-blend.sh --gpu` passed 293/293 image checks, including a new multi-phase lifetime probe: after another differently colored pair reuses the pool, the queued 0.75 phase still reads B191/G0/R64. The 20→60 display fixture passed 7/7 with 20 source + 40 generated = 60 output and 139 complete pairs. Sol's strict 60→120 rerun passed 29/30 at 119.07 FPS, mean 8.3987 ms, P95 8.333 ms; two local runs had failed under a system load of roughly 5–8 with `omlx-server` at 123% CPU, so the environment-sensitive result is reported rather than hidden. The completion-handoff experiment (deferred UI publication) was implemented, measured as neutral, and rolled back after review found a stale-publication risk. / Flow GPU 图像检查 293/293，通过新增的多相位生命周期探针：另一对不同颜色帧对复用池后，排队的 0.75 相位仍为 B191/G0/R64。20→60 显示测试 7/7，源 20 + 生成 40 = 输出 60，139 个完整帧对。Sol 的严格 60→120 复跑 29/30、119.07 FPS、均值 8.3987ms、P95 8.333ms；本地两次在 `omlx-server` 123% CPU、load 5–8 的高负载下失败，最终如实记录环境敏感结果。完成回调交接实验已实现、测得无提升，并因过期发布风险回滚。

**Installed / 已安装.** Build 0.2.0 (132) was installed to `/Applications/MoniView.app`; strict ad-hoc signature verification passed and the built/installed SHA256 agree: `bd0b852c389675123ecb4e4f2ca0c6498c695b90d99181bb1727b18d77ab6bfd`. Camera and microphone access were granted after the re-signing prompt; the previous build (131) was moved to the Trash. / 0.2.0（132）已安装，严格临时签名校验通过，构建与安装二进制哈希一致；重新签名后已允许摄像头与麦克风权限；上一版 131 已移入废纸篓。

## Recording and scheduling safety — 2026-10-20 / 录制与调度安全修复

Base `266fc74`, macOS 27.0.1, M5 Max, Jemdo Video not connected during the CPU runs. / 基线 `266fc74`，macOS 27.0.1，M5 Max；CPU 测试期间未连接 Jemdo 采集卡。

**Changes / 修改.** Video writes now require a finite, non-negative, strictly increasing PTS and a frame size matching the writer; duplicate, rewound or wrong-size samples are counted as drops instead of aborting the file. A window recording is primed from the newest cached picture at the host-clock recording start so an idle ScreenCaptureKit stream still anchors the writer before the audio FIFO fills, and the final picture is repeated at stop to cover an otherwise idle tail. Recording is refused while a format switch is pending. Device ingest is bound to the current input token and the post-switch mailbox clear runs synchronously after the video queue drains only while the device still owns the preview and its configuration generation is current, so a late device task cannot seize a window source. Camera permission granted in System Settings now reconnects the selected device on return to the app. Diagnostics clamp invalid frame durations instead of passing NaN/Inf into JSONSerialization. The Core Image interpolation fallback retains its source pixel buffers and images through GPU completion. Blank draws now obey the presentation and GPU limits and hold their own presentation token until that drawable's callback or GPU failure releases it; a stream switch drops only the logical request, every submitted token keeps an independent deadline watchdog plus a shared recovery check at its deadline plus 0.25 s, and completed callbacks wake the latest state so a superseded blank cannot strand the next frame; a lost callback keeps the count and relies on the bounded layer-retirement recovery; returning from occlusion grants outstanding presentations a grace period, generated midpoints use the capture's long edge for `.native`, and dedup gaps no longer reset the midpoint cadence evidence. / 视频写入要求有限、非负且严格递增的 PTS，尺寸必须与 writer 一致；重复、回退或错误尺寸样本只计为丢弃，不再终止整段录制。窗口录制只用缓存画面、以主机时钟作为录制起点启动 writer，静止 ScreenCaptureKit 流也能在音频 FIFO 填满前建立起点；停止时重复最后一张画面覆盖空闲尾段。格式切换期间拒绝开录。设备投递绑定当前输入 token，切换后在视频队列排空后同步清空邮箱，且仅限设备仍拥有预览、配置代际仍有效时执行，迟到的设备任务不能夺回窗口来源。系统设置授予相机权限后返回应用会自动重连所选设备。诊断对非法帧间隔写 0，避免 NaN/Inf 进入 JSONSerialization。Core Image 插帧兜底路径把源像素缓冲与图像保活到 GPU 完成。清屏绘制遵守呈现与 GPU 限流，占用呈现 token 直到回调或失败路径释放，并释放共享 GPU 槽；遮挡恢复给未完成呈现宽限；中间帧的 `.native` 目标按采集长边计算；去重间隙不再污染中间帧节奏证据。

**Validation / 验证.** `swift build -c release` passed. All eleven CPU suites passed, including the extended recorder fault-injection fixture (new scenarios 12/13: non-increasing PTS, wrong-size frames, primed idle recording with an asserted final tail frame). `test-mac-window-capture.sh` passed 26 checks against a real ScreenCaptureKit session. The preview display fixture compiled in testing mode. `test-ai-gpu`, `test-flow-blend --gpu`, `test-frame-interpolator-gpu`, `test-interpolation-spatial-gpu --gpu` and `test-metal-upscaler-lru --gpu` passed. `test-window-audio-capture.sh` remains device-dependent and skips without the card's audio input. / Release 构建通过；11 个 CPU 套件全过，录制故障注入新增场景 12/13（PTS 非递增、尺寸不符、静止窗口补帧并断言尾帧覆盖）。真实 ScreenCaptureKit 窗口采集 26 项通过；显示 fixture 在测试模式编译通过；五个 GPU 套件通过。未插采集卡时窗口音频脚本按设计跳过。

**Not included / 本次未做.** The FlowBlend 3× phase-output lease (queued phase textures are still recycled with the producing command), presenting generated frames during calibration, separating the first spatial demotion from the overload cooldown, and moving the completion-handoff signal ahead of the main-queue barrier remain open. The external report's claim that `init` never calls `recorder.setPicture` was disproved: recording sets it on every start (`CaptureManager.startRecording`). No threshold, sample count or acceptance gate was relaxed. Hardware, sandbox, game-quality and long-run measurements remain pending. / 光流 3× 相位输出的租约（排队相位纹理仍随生成命令回收）、校准期生成帧上屏、首次空间降档与冷却分离、完成回调信号前移仍未做。外部报告“init 从未调用 recorder.setPicture”不成立：每次开始录制都会设置。未放宽任何门槛、样本数或验收条件；硬件、沙盒、游戏画质与长跑测量仍待实机。

**Installed / 已安装.** Build 0.2.0 (131) was installed to `/Applications/MoniView.app`; strict ad-hoc signature verification passed and the built/installed binary SHA256 agree: `3a3e9ea53b103254fbc7c7ef55eecdaac09380205da74773ecdc1cd6769eda35`. Launching with no capture device connected showed the explicit video-input prompt. The previous installed build (130) was moved to the Trash. / 0.2.0（131）已安装到 `/Applications/MoniView.app`，严格临时签名校验通过，构建与安装二进制哈希一致；未连接采集卡启动时正确显示选择视频输入提示。上一版 130 已移入废纸篓。

## Smoothness capture cadence — build 130, 2026-10-09 / 流畅默认采集节奏

At the user's request, Smoothness now explicitly turns Follow off, while Quality turns it on. `QualityPreset.followsContentRate` drives both application and preset matching, so capture-cadence Smoothness stays selected instead of becoming Custom on capability refresh. Native still preserves the user's cadence basis while disabling interpolation. UI captions and both README languages reflect the difference. / 按用户要求，流畅预设明确关闭跟随，画质明确开启。预设的独立跟随值同时用于应用和匹配，能力刷新后采集节奏的流畅档不会被误判自定义；原生关闭插帧并保留用户的节奏选择。界面摘要与中英文README同步说明区别。

Capture compatibility tests cover both previous Follow values, all previous engines and full/fallback/no-engine capabilities; localization and release packaging passed (`build/acceptance-130-{capture,localization,package}.log`). Installed 0.2.0 (130); strict ad-hoc signature verified and built/installed SHA256 agree: `c671349c30408511097b0041d7e9f29c05393d08fe6cf5efcf186809d7d513f4`; build129 backed up. Native UI Quality→Smooth→Quality→Smooth confirmed 0.80/on and 0.60/off respectively, with interpolation and Force enabled. Smoothness was selected after that check; the later resumed session restored its starting Native configuration. / 兼容测试覆盖两种历史跟随状态、各旧引擎及完整／回退／无引擎能力；本地化、发布构建通过。130版已安装、临时签名严格验证及哈希一致，129版备份；实机往返切换确认画质0.80／跟随开、流畅0.60／跟随关，均自动开启插帧与强制；该次检查后选中流畅，之后恢复会话完成时还原当时起始的原生配置。

**Real game observations on build129 / 129版真实游戏观测.** Five-second snapshots (`build/acceptance-129-live-20261009.jsonl`) are runtime observations, not the strict per-drawable test. Jemdo1080p60 on this Mac: Quality/Follow on recorded 27 visible samples over130s, output59–61 FPS, generated30–31, P95≈16.667ms; Flow0.60/Follow on recorded31 samples over150s, output59–61, generated29–31, reported interval P95 range16.667–33.333ms. Flow0.60/Follow off recorded27 samples over130s, two hidden and25 visible; all25 visible had generation, output107–119 (sample mean114.92), generated52–60, reported interval P958.333–16.667ms. All85 snapshots reported the source MetalFX3024×1701 target; hidden samples do not prove actual processing. A separate transient HUD readout while opening the panel was103FPS/generated48. / 本机Jemdo1080p60逐5秒记录不是严格逐drawable测试：画质跟随开，130秒27个可见样本，输出59–61、生成30–31、P95约16.667ms；光流0.60跟随开，150秒31个样本，输出59–61、生成29–31、P95范围16.667–33.333ms；光流跟随关，130秒27个样本中2个隐藏、25个可见，可见样本均有生成，输出107–119（样本均值114.92）、生成52–60、P958.333–16.667ms。全部85个快照报告原帧MetalFX目标3024×1701，隐藏样本不证明实际处理；打开面板时另有瞬时103／生成48读数。

**User acceptance and limits / 用户接受与边界.** The user explicitly accepted the observed game's clarity and smoothness (“清晰度和流畅度都可以”). This is a subjective acceptance for that device/game/observed configuration. Sol reviewed the130 preset diff with no code blocker. The129 measurements demonstrate generation and source enlargement, not constant120,120 independent game frames, all scenes or measured HDMI latency. The130 restart/permission/window transition log includes zero-output/rebuild observations while diagnostics were nonhidden (current-desktop visibility was not confirmed), one28FPS/generated0 sample, and subsequent hidden/paused samples (`build/acceptance-130-live-20261009.jsonl`); these are not a stable performance pass. Runtime observations of129 are not relabeled as130 measurements. A separate bounded follow-up is retained in `build/acceptance-130-live-steady-20261009.jsonl`. / 用户明确接受所观察游戏的清晰度和流畅度，仅代表该设备／游戏／当时配置的主观接受。Sol审查130预设差异未发现代码阻塞。129记录证明真实生成和原帧放大，不认证恒120、120张独立游戏画面、所有场景或HDMI延迟。130重启／授权／窗口过渡记录包含诊断非hidden时的零输出和重建（当前桌面可见性未确认）、一项28帧／生成0及后续隐藏暂停，不算稳定性能通过；129结果不冒称130新测量，另行保存有界后续采样。

**Resumed check / 恢复后检查.** After the user's local-model pause, the CPU snapshot no longer showed the previous high LM Studio load; this does not prove isolated GPU conditions. The bounded five-minute follow-up (`build/acceptance-130-live-idle-20261009.jsonl`) includes a separate read-only WindowServer check for whether MoniView is on the current desktop. It recorded 61 snapshots from 2026-10-09T06:54:41Z to 2026-10-09T06:59:46Z (UTC): 0 on the current desktop, 61 hidden/paused, capture 59–61 FPS. Thus this follow-up is SKIP for visible performance, not PASS or proof of a rendering regression. The previous negative/transition observations remain preserved. Quality→Native restored strength1.00, interpolation/Force off and the original saved Follow-on value; the capture settings panel was restored. Sol's final source/UI/check review is separate from the still-pending visible runtime acceptance. / 用户暂停本地模型后，CPU快照中不再出现之前LM Studio的高占用，但不代表GPU已隔离。恢复后的有界5分钟记录同时只读检查WindowServer中MoniView是否出现在当前桌面：61个快照，当前桌面可见0个、隐藏暂停61个、采集59–61帧。因此本段可见性能判定为SKIP，不算通过，也不能证明渲染退化；之前的不利／过渡记录保留。画质→原生还原强度1.00、插帧及强制关闭和原保存的跟随开启值，恢复采集设置面板。源码／界面／检查验收与尚待完成的可见运行验收分别记录。

## Preset strength adjustment — build 129, 2026-10-09 / 预设强度微调

Smoothness now uses strength 0.60 instead of 0.55; Quality remains 0.80 and Native remains 1.00. The new-settings default, resolved-engine captions, both UI languages and both READMEs agree. Existing saved custom settings retain their values until a preset is selected. / 流畅强度由0.55调整为0.60；画质保持0.80，原生保持1.00。新设置默认值、引擎回退说明、中英文界面及README同步；已保存的自定义数值保留，重新选择预设时应用新值。

Capture/preset compatibility and localization checks passed (`build/acceptance-129-capture.log`, `build/acceptance-129-localization.log`); release packaging passed (`build/acceptance-129-package.log`). Installed 0.2.0 (129), strict ad-hoc signature verified; built and installed binary SHA256 both `fbc580985d8ae9ca21f6fc50b3db5e821e21e7621851746ce92f80bc4435c421`; build 128 backed up. Native UI switching confirms Smoothness 0.60 with Flow and interpolation enabled, and Quality 0.80 with High1080p; the previous Quality selection was restored. / 预设兼容、本地化及发布构建通过，129版临时签名安装、严格验签及二进制哈希一致，128版已备份。实机界面切换确认流畅0.60／光流／插帧开启，画质0.80／高1080p；验收后还原之前选中的画质档。

This raises the sharpening parameter, not the output resolution or interpolation multiplier. The build-128 GPU results below remain historical measurements at 0.55 and do not certify build 129 at 0.60. Live follow-up on build 128 recorded capture 59–61 FPS for about five minutes, but every sample was hidden/paused, so none was accepted as presentation evidence. Build 129 requested camera permission again; real-game detail and visible output acceptance remain pending. / 本次提高锐化参数，不改变放大尺寸或插帧倍数。下方128版GPU结果仍是0.55的历史实测，不代替129版0.60性能验收。128版后续约5分钟记录采集59–61帧，但全部样本处于隐藏暂停状态，均不计呈现验收。129版再次请求摄像头授权，真实游戏细节及可见输出验收仍待完成。

## Validated GPU matrix — build 128, 2026-10-09 / 128版已验证GPU矩阵

This section supersedes earlier ladder and performance claims for the listed configurations. All GPU runs use synthetic sources, the production renderer and this Mac's 120 Hz display; locked, occluded or minimized sampling returns SKIP, never PASS. / 本节替代下方同配置的历史阶梯与性能结论。GPU 测试使用合成源、生产渲染器及本机 120 Hz 屏幕；锁屏、遮挡或最小化期间的无效采样返回 SKIP，不算通过。

**Repair / 修复.** Original frames keep the chosen MetalFX target under interpolation pressure. Cadence-only demotion starts after 16 generation-batch cost samples, excluding initial calibration as standalone demotion evidence; cost-overload protection remains active. The generated-frame spatial ladder measures every accepted presentation against its interpolation slot, including native fallback. A gap beyond four slots clears both cadence and inference-size recovery evidence. First establishing the pair slot, a change exceeding 5% from its fixed reference, queue-configuration invalidation, display/size/source changes and cost demotion invalidate the corresponding recovery evidence. Small PTS jitter does not continuously move the reference. With Force on, cost alone reduces generated spatial quality only when the measured full pair exceeds its actual period, rather than a reserved fraction of that period; actual cadence shortfalls still demote. Spatial recovery needs 32 fresh intervals with mean ratio at most 1.02, a pair frame, a slot at least 12 ms and ten seconds since the last recovery attempt. / 原帧在插帧压力下保留所选 MetalFX 目标。仅凭呈现节奏的降档需先积累 16 次生成批次成本，避免冷启动单独触发误降档；成本超预算保护仍生效。生成帧空间处理阶梯按插帧时隙统计全部有效呈现，原帧回退不能掩盖少掉的生成帧。超过四时隙的停顿同时清除呈现与推理尺寸恢复证据。首次建立基准、偏离固定基准超过 5%、队列配置失配以及显示器／尺寸／来源变更或成本降档会使对应旧证据失效；轻微 PTS 抖动不逐帧移动基准。强制开启时，仅凭成本降生成帧空间质量需超过完整帧对实际周期；低于该周期但超过保守余量预算不再误降档，实际呈现不足仍可降档。恢复需要新基准下 32 个间隔、平均比值不高于 1.02、配对帧、至少 12 毫秒时隙，且距上次恢复尝试超过 10 秒。

**Flow scheduling / 光流调度.** Flow's measured processing cost already includes the CPU prefix from encode start through GPU completion. Its earliest completion is now `max(planningNow + measuredGPUCost, encodingStarted + measuredCost)` with a 2 ms GPU reserve before sufficient samples, without another fractional-slot reserve; adding the full cost to planning time counted work already done twice. VT tiers retain their existing lead. Queue bounds, actual presentation ordering and deadline checks remain active. This is a completion estimate, not controller/HDMI latency telemetry. / 光流耗时包含编码起点至 GPU 完成的 CPU 前置工作。现在从原编码起点计算预计完成时间，并保留当前时点之后尚未执行的实测 GPU 耗时（样本不足时保留 2 毫秒）；不再重复加已完成的工作，也不额外预留部分显示时隙。VT 档保持原提前量；队列上限、呈现顺序及期限检查持续生效。这是完成时间估算，不是操作／HDMI 延迟测量。

**Independent code review / 独立代码复核.** Sol replayed the current function and queue reset: 31 old native intervals cannot restore the first new pair; the 32nd fresh interval is required; a 120→60 slot change starts over; +2%/+4% jitter retains the reference but accumulated +6% clears it; a queue mismatch advances the epoch and clears ratio, timestamp, slot and inference recovery evidence. Its two final code blockers are closed. / Sol 原样提取当前函数与队列重置进行 CPU 回放：31 个旧原帧样本不能让首个新帧对恢复；需第 32 个新间隔；120→60 时隙变更重新累计；+2%／+4% 抖动保留基准，累计 +6% 清窗；队列失配递增代际并清除比值、时间戳、时隙及推理恢复证据。最后两项代码阻塞已关闭。

**Validation / 验证.** The final strict Flow run (`build/acceptance-128-strict120-final.log`, screen/0.55/low latency/Force/Follow, unique synthetic 1080p60, 1512×851 window) passed 30/30 strict windows over 30.000 s: source 58.27 + generated 58.27 = 116.53 FPS, mean interval 8.581 ms, P95 8.333 ms; source MetalFX retained 3024×1701. The unchanged gate requires at least 27/30 windows, mean at most 8.9 ms and P95 at most 12.5 ms. / 最终严格光流测试（匹配屏幕／0.55／低延迟／强制／跟随、合成独立 1080p60、1512×851 窗口）采样 30.000 秒、30/30 窗口通过：原帧 58.27＋生成 58.27＝116.53 帧，平均间隔 8.581 毫秒，P95 8.333 毫秒；原帧 MetalFX 保持 3024×1701。门槛未降低：至少 27/30 窗口、平均不高于 8.9 毫秒、P95 不高于 12.5 毫秒。

Quality 30 in 60 (`build/acceptance-128-quality30-final.log`, screen/0.80/High1080p/Force/Follow) passed 7/7, approximately 30 source + 30 generated = 60 FPS, 210 complete pairs, P95 16.667 ms, full midpoint processing in the steady window. The strengthened overload fixture (`build/acceptance-128-overload-final.log`) passed 824 injections, MetalFX 3024×1701 plus generation in every one of seven steady samples, demotion plus generation together in ten samples, and generation after minimize/restore. These checks assert the target and actual generation together, not independent counters. / 画质档 60 帧采集中的 30 帧内容通过 7/7 窗口、原帧与生成各约 30 帧、210 个完整帧对、P95 16.667 毫秒，稳定窗口内中间帧保持完整处理。强化超预算测试通过 824 次注入：七个稳定采样均同时保持 MetalFX 3024×1701 与生成帧，十个采样降档与生成同时存在，最小化恢复后有生成。

Smoothness 30 in 60 after engine switching and stop/start (`build/acceptance-128-switch30-final.log`) passed 7/7 steady and 6/6 restart windows, source and generated rates about 30 each, 210 steady and 180 restarted complete pairs, P95 25.000 ms. Four pre-minimize steady samples retained full-quality midpoints. Sol’s final read-only log review accepted the complete bounded matrix; its targeted code review and CPU replays confirmed the startup gate, the slow-prefix GPU reserve, the Force reserve-budget rule, the missing-cost lower bound and all previously listed code blockers closed. / 流畅档引擎切换与停开恢复通过 7/7 稳定窗口、6/6 恢复窗口，原帧和生成帧各约 30 帧，稳定／恢复分别 210／180 个完整帧对，P95 25.000 毫秒；最小化前四个稳定采样保持完整中间帧质量。Sol 最终只读日志复核接受整套有限本地验收，定向代码审查与 CPU 回放确认启动保护、慢 CPU 前缀后的 GPU 余量、强制模式余量预算规则、缺失成本的下界保护及此前所有代码阻塞已关闭。

**Build and checks / 构建与检查.** Capture compatibility, 372 interpolation-policy checks, localization (284 keys per locale, 568 UI values, four permission messages), compile-only and the release package passed. Build 0.2.0 (128) is locally ad-hoc signed and installed; strict signature verification, bundled LICENSE comparison and packaged/installed binary SHA256 agreement passed: `0680894b412748b4c39314acb686fd49f549e0596613490a2664988b145e3453`. Build 127 is backed up locally. / 采集兼容、372 项插帧策略、本地化（每语言 284 键、568 个界面值、4 项权限消息）、测试编译及发布包构建通过。0.2.0（128）临时签名安装，严格签名检查、随包许可比对及打包／安装二进制哈希一致；127 版已本地备份。Native UI checks confirmed Quality automatically enables High1080p at 0.80 with Force/Follow, Native disables interpolation and grays the quality selector with “Interpolation off” at 1.00, and Smoothness re-enables Flow at 0.55 with Force/Follow. The previous custom Follow-off setting was restored after this check. Camera permission is requested again after the ad-hoc identity change; live input validation waits for the user to unlock the Mac and grant camera access; the UI tool reported the session locked after installation. / 实机界面确认：画质预设自动开启高1080p／0.80／强制／跟随；原生预设关闭插帧、强度1.00，质量选择器置灰并显示插帧关闭；流畅重新开启光流／0.55／强制／跟随。验收后已还原原先自定义的跟随关闭设置。临时签名身份变化触发摄像头重新授权，安装后界面工具提示会话已锁屏，真实输入复核等待用户手动解锁并在系统弹窗授权。

**Limit / 边界.** These gates do not certify real-game face detail, HDMI latency, long-session thermal behaviour or other hardware. At refresh saturation generated frames may use a lighter spatial pass while original-frame enhancement remains intact. “120” names the target and test regime, not a guarantee of 120 unique game frames or an exact 120 at every instant. With Follow on, a 30 FPS game in a 60 FPS signal targets 30×2=60; Follow off can pair capture timestamps to target 60×2=120, including repeats. / 合成验收不认证真实游戏脸部细节、HDMI 延迟、长时间发热或其他硬件。占满显示时隙时，生成帧可能降低空间处理，原帧增强保留。120 表示目标与测试配置，不保证每一时刻精确 120 或 120 张独立游戏画面。跟随开启时，60 帧采集中的 30 帧游戏按 30×2=60；关闭跟随后可按采集时间戳尝试 60×2=120，其中包含重复内容。

## Historical smooth-preset ladder result — build 126, 2026-10-09 / 流畅档阶梯历史结果

**Repair / 修复.** The lateness trigger now counts presentation intervals past 1.5 slots on every pair frame rather than deadline lateness, a gap past four slots clears both counters, the cost-based demotion and a drawable-size change clear the restore evidence, and the restore needs 90 consecutive on-slot presentations, a slot of at least 12 ms and ten seconds since the last attempt. A locked session is refused with SKIP instead of being reported as a renderer failure. / 迟到触发改为在每个帧对帧上统计超过 1.5 时隙的呈现间隔，而不是期限迟到；超过四个时隙的停顿清零两个计数；成本降档与绘制尺寸变化清除恢复证据；恢复需连续 90 次按时隙呈现、时隙不低于 12 毫秒且距上次尝试超过 10 秒。锁屏会话以 SKIP 拒绝，不再误报为渲染器故障。

**Acceptance on the then-tested revision (f5b8e95) / 当时测试版本验收.** Three gates, all on the 120 Hz internal display, run one at a time with the production renderer.

- Strict 60 to 120, viewport-sized target, flow engine, strength 0.55: 30/30 strict windows, source 58.50 + generated 58.53 = 117.03 FPS, mean interval 8.54 ms, P95 8.33 ms over 30 s. The midpoint spatial pass was demoted for that phase (cheap) and returned to full once interpolation stopped, which is the lever the rate needs. / 严格 60→120、视口目标、光流、强度0.55：30/30 窗口，原帧58.50＋生成58.53＝117.03帧，平均间隔8.54毫秒，P95 8.33毫秒，采样30秒。该阶段中间帧降为廉价路径，停止插帧后恢复完整，正是维持该帧率所需的杠杆。
- Smooth 30 in 60 (the user's game shape), viewport target, flow, strength 0.55: 7/7 windows, 29.997 + 29.997 = 60 FPS, 209 complete pairs, interval P95 16.667 ms, midpoint spatial pass full throughout the steady window. / 流畅档 30 帧内容（用户实际形态）：7/7 窗口，29.997＋29.997＝60帧，209完整帧对，间隔P95 16.667毫秒，稳定窗口内中间帧保持完整。
- Quality 30 in 60, viewport target, strength 0.80: 7/7 windows, 30.000 + 30.000 = 60 FPS, 210 complete pairs, interval P95 16.667 ms, midpoint spatial pass full. / 画质档 30 帧内容：7/7窗口，30.000＋30.000＝60帧，210完整帧对，间隔P95 16.667毫秒，中间帧保持完整。

**Checks / 检查.** Capture compatibility (eight target-size assertions plus the preset matrix), 372 interpolation-policy checks, localization (284 keys per locale, 568 UI lookups, four permission messages) and a compile-only fixture run all passed. / 采集兼容（8项目标尺寸断言与预设矩阵）、372项插帧策略、本地化（每语言284键、568次界面查询、4项权限消息）与夹具仅编译全部通过。

**Independent review / 独立复核.** A separate read-only agent refuted two earlier claims of this work: the first lateness trigger demoted the comfortable case permanently (a fixed 8.3 ms phase offset read as a shortfall), and the Smoothness summaries, both localization tables and the interpolation document still promised a source-size target. It then found three further holes in the rewritten trigger: intervals measured only from midpoint to endpoint, a gap longer than four slots not clearing the restore counter, and stale restore evidence surviving a cost demotion or a resize. All five findings were fixed before this acceptance. Its own GPU runs were inconclusive because the session was locked, which the fixture now reports as SKIP. / 独立只读代理反驳了本工作的两处说法：最初的迟到触发把固定 8.3 毫秒相位差当成短缺，使舒适场景长期降档；流畅摘要、两份本地化表与插帧文档仍声称原始尺寸目标。随后又指出改写后触发的三个漏洞：间隔只测「中间帧→端点」、超过四时隙的停顿不清零恢复计数、成本降档或缩放后仍继承恢复证据。五处均已在本验收前修正。其自身 GPU 运行因锁屏无法结论，夹具现以 SKIP 报告。

**Limit / 边界.** These are synthetic sources and presentation-interval measurements on one host. Real game picture quality, HDMI latency, thermal behaviour over long sessions, and the subjective look of faces remain unverified. At a rate that uses every display slot the generated frames deliberately run without their spatial pass, so their detail stays below the source frames'. / 以上为合成源与单机呈现间隔测量；真实游戏画质、HDMI 延迟、长时间发热与脸部观感仍未验证。占满显示时隙的帧率下，生成帧按设计不执行空间放大，细节低于原帧。

## Historical smoothness enlargement and the 120 Hz output rate — build 124, 2026-10-09 / 流畅档放大与120Hz输出

**Finding / 发现.** Smoothness was the only preset with a native processing target, so it never ran MetalFX: the 1920 to 3024 enlargement of the drawable was a plain resize. On one real captured frame at the preset's own strength, that path measured laplacian 4.34 and tenengrad 13.51, against 14.26 and 17.59 for the same frame enlarged by MetalFX at the same sharpening. The preset the user picks for fluidity was therefore also the softest by a factor of three in high-frequency energy. / 流畅优先是唯一使用原始处理目标的预设，因此从不执行 MetalFX：1920 到绘制尺寸 3024 的放大只是一次普通缩放。同一真实采集帧、同一预设强度下，该路径拉普拉斯 4.34、梯度 13.51，而同一帧经 MetalFX 放大后为 14.26 与 17.59。用户为流畅而选的预设，高频细节反而只有三分之一。

**Repair / 修复.** Smoothness now uses Match Display bounded to the visible viewport (low latency keeps the viewport cap), so source frames are enlarged by MetalFX. Holding the resulting output rate needs the generated frames to pay less: sustained late presented pairs demote the midpoint's spatial pass through a bounded, decaying counter, and the retry is gated on the pair period still holding spare display slots (slot >= 12 ms), so a rate already using every slot does not thrash. / 流畅优先改用按可见视口限制的匹配屏幕，原帧由 MetalFX 放大。守住由此产生的输出帧率需要生成帧更省：帧对持续迟到时通过有界、带衰减的计数退回中间帧的空间放大；重试要求帧对周期仍有余量（时隙≥12毫秒），已占满时隙的帧率不会反复试探。

**120 Hz acceptance / 120Hz验收.** 60 FPS synthetic content, 120 Hz internal display, 1512x851 window, flow engine, strength 0.55, force on. Strict 60→120 gate: 29/30 windows, source 58.27 + generated 58.23 = 116.50 FPS output, mean interval 8.58 ms, P95 8.33 ms, 30 s sampled. Controls on the same gate: native target 29/30 (no enlargement at all), viewport target without the lateness trigger 26/30 (FAIL), viewport target with the demotion injected 30/30. / 60帧合成内容、120Hz内屏、1512x851窗口、光流引擎、强度0.55、强制开启：严格60→120验收 29/30 窗口，原帧58.27＋生成58.23＝116.50帧输出，平均间隔8.58毫秒，P95 8.33毫秒，采样30秒。同一验收的对照：原始目标29/30（完全不做放大）、视口目标但无迟到触发26/30（不通过）、视口目标并注入降档30/30。

**Comfortable case / 余量充足的情况.** 30 FPS content inside a 60 FPS signal keeps full-quality midpoints: 7/7 windows, 30.00 + 30.00 FPS, 209 complete pairs, pair estimate 15-16 ms against a 30 ms budget, and the tick diagnostics report the full spatial pass after the first two seconds. / 60帧信号中的30帧内容仍保持完整质量的中间帧：7/7窗口、30.00＋30.00帧、209完整帧对、帧对15–16毫秒／预算30毫秒，逐秒诊断在最初两秒后显示完整空间放大。

**Checks / 检查.** Capture compatibility (eight target-size assertions and the preset matrix), 372 interpolation-policy checks and localization all passed after the preset change. / 预设改动后，采集兼容（8项目标尺寸断言与预设矩阵）、372项插帧策略与本地化全部通过。

**Limit / 边界.** The 120 Hz numbers are synthetic-source and presentation-interval measurements, not game image quality, HDMI latency or thermal evidence. At a rate that uses every display slot the generated frames run without their spatial pass, so their detail stays below the source frames' by design; the source frames are what the user reads as sharpness. / 120Hz数据来自合成源与呈现间隔测量，不代表游戏画质、HDMI延迟或发热结论。占满显示时隙的帧率下，生成帧按设计不执行空间放大，其细节低于原帧；用户感知的清晰度来自原帧。

## Interpolated-frame detail pass — build 121, 2026-10-09 / 生成帧细节处理

**Cause / 原因.** Since `e9fc7b1` every generated midpoint skipped the spatial pipeline and was enlarged to the drawable with one cheap resize. With interpolation on, every second presented frame was therefore visibly softer than its neighbouring source frames, which reads as blur on faces in motion. The source-frame path itself was unchanged relative to the evening before; only the overload cap from `32332a5` had regressed it, and that was removed in `af92a3d`. / 自 `e9fc7b1` 起，所有生成中间帧都跳过空间放大，只用一次廉价缩放拉到绘制尺寸；开启插帧时每隔一帧明显比相邻原帧软，运动中的脸因此显得糊。原帧路径相对前一晚并未变化，此前只有 `32332a5` 的超预算降档造成回退，已在 `af92a3d` 取消。

**Repair / 修复.** Only the Low tier keeps the inference-size midpoint plus one cheap resize; Medium, High and Flow Beta now run the midpoint through the same MetalFX/Lanczos enlargement and sharpening as source frames. The final fit keeps its previous resampling (macOS already applies the context's high-quality downsample), and the enhancement sharpening moved after the fit so it lands on displayed pixels instead of being averaged away by the later resize. / 仅低档保留「推理尺寸 + 一次轻量缩放」；中、高与光流 Beta 的中间帧与原帧走同一套 MetalFX/Lanczos 放大与锐化。最终适配保持原有重采样（macOS 上下文已默认高质量降采样），增强锐化移到适配之后，作用在实际上屏的像素上。

**Cost / 成本.** Offscreen measurement on this M5 Max with the 1080p fixture at a 3024x1701 target: MetalFX plus sharpen 1.26 ms median, Lanczos plus sharpen 1.00 ms, the cheap midpoint resize 0.78 ms. The added pass is roughly one millisecond per pair. / 本机 M5 Max 离屏实测（1080p 输入、3024x1701 目标）：MetalFX＋锐化中位 1.26 毫秒，Lanczos＋锐化 1.00 毫秒，中间帧的廉价缩放 0.78 毫秒；新增一步每帧对约一毫秒。

**Native synthetic acceptance / 原生合成源验收.** Flow Beta, Medium and High each ran 30 FPS unique content inside a 60 FPS stream at Match Display, low latency off, Force on, 3024x1701 processing, 120 Hz display: all seven steady windows showed about 30 source plus 30 generated FPS (High 30.13+29.70, Medium 30.00+30.00, Flow 30.00+30.00), 208-210 complete pairs, presentation interval P95 16.67 ms and pair estimate P95 17.2 ms (Flow), 29.7-31.2 ms (High) against a 30 ms pair budget, so the High tier sat at or slightly above budget in seven of fifteen sampled windows while Force kept the output at 60. The spatial-overload probe still retained MetalFX 3024x1701 across seven samples under 930 injected overloads. / 光流 Beta、中、高三档均以匹配屏幕、关闭低延迟、开启强制、3024x1701、120Hz 显示运行 30 帧唯一内容（60 帧信号）：7 个稳定窗口全部约 30 原帧＋30 生成帧（高 30.13+29.70，中 30.00+30.00，光流 30.00+30.00），完整帧对 208–210，呈现间隔 P95 16.67 毫秒；帧对估算 P95 光流 17.2 毫秒、高 29.7–31.2 毫秒（预算 30 毫秒）：高清晰档在 15 个采样窗口中有 7 个略超预算，强制模式仍把输出保持在 60 帧。超预算探针在 930 次注入下仍保持 MetalFX 3024x1701。

**Checks / 检查.** Capture compatibility (including the eight target-size assertions and the preset matrix), 372 interpolation-policy checks, localization (284 keys per locale, 568 UI lookups, 4 permission messages) all passed. Release arm64 build 121 packaged; the installed bundle was replaced after backing up the previous build. / 采集兼容（含 8 项目标尺寸断言与预设矩阵）、插帧策略 372 项、本地化（每语言 284 键、568 次界面查询、4 项权限）全部通过；121 Release arm64 打包完成，安装替换前已备份上一版。

**Adaptive midpoint quality / 中间帧自适应画质.** A tier that cannot lower its inference size now demotes its generated midpoint to the cheap resize when a successful pair misses its period, instead of the renderer dropping pairs; ninety comfortable presented pairs plus a ten-second interval restore the full pass, and a pair that still misses demotes it again. The overload probe asserts the demotion and that generation continues, but the run itself is still pending: the screen was locked during the last attempt. / 无法降低推理尺寸的档位在成功帧对超期时，先把中间帧退回廉价缩放，而不是直接丢帧；连续 90 个稳定上屏帧对且间隔超过 10 秒后恢复完整放大，若再次超期则重新退回。超预算探针已加入降档与持续生成断言，但本轮运行待补：最近一次尝试时屏幕处于锁定状态。

**AI availability on this host / 本机 AI 超分可用性.** Probing the system scaler directly: `VTLowLatencySuperResolutionScalerConfiguration.supportedScaleFactors` returns `[1.5]` for 1280x720, `[1.5, 2.0]` for 960x540, and an empty list for 1920x1080, 1440x1080, 1920x1200, 2560x1440 and 3840x2160. `AIUpscalerSupport.isSupported` is true, so the picker still offers AI super-resolution, but at the capture resolutions this user runs it has no session to start and the panel reports the unsupported-input reason. Detail synthesis is therefore not a lever for the reported 1080p softness on this hardware; MetalFX plus sharpening is the ceiling for that input, which is why the earlier offscreen comparison found MetalFX retaining more high-frequency energy than Lanczos (laplacian 15.6 versus 5.3 on the same crop at equal sharpening). / 直接探测系统放大器：1280x720 返回 `[1.5]`，960x540 返回 `[1.5, 2.0]`，而 1920x1080、1440x1080、1920x1200、2560x1440、3840x2160 均为空列表。`AIUpscalerSupport.isSupported` 为真，因此选择器仍会列出 AI 超分，但在该用户使用的采集分辨率下没有可用会话，面板会给出「不支持此输入尺寸」的说明。也就是说在本机，细节重建不是 1080p 发软的可用解法：MetalFX 加锐化就是该输入的实际上限，这也解释了此前离屏对比中同锐化下 MetalFX 的高频能量高于 Lanczos（拉普拉斯 15.6 对 5.3）。

**Limit / 边界.** These are synthetic sources and offscreen timings. Real-game detail, HDMI latency, long-run thermals and the subjective sharpness of faces still need the user's own comparison; a 1080p feed upscaled to 3024 cannot recover detail the capture never contained. Replacing the bundle with a new local signature invalidates the previous camera and screen-recording grants, so one system prompt has to be accepted per replacement. / 以上为合成源与离屏计时；真实游戏细节、HDMI 延迟、长时间发热与脸部观感仍需用户自测。1080p 信号放大到 3024 无法还原采集本身没有的细节。用新的本地签名替换应用会使原有摄像头与录屏授权失效，每次替换需要重新确认一次系统授权。

## Match Display source-detail regression — build 120, 2026-10-08 / 匹配屏幕细节回退修复

**Cause and scope / 原因与范围.** The overload path introduced in `32332a5` capped source-frame spatial scaling at 1.25× and then native size, without upward recovery until a configuration reset. At native size MetalFX enlargement was bypassed even with Match Display selected. This affects interpolation combined with an enlargement target; it does not explain a reduction in the default native-input Smoothness preset or interpolation-off Native enhancement. The spatial scaler, sharpening constants and preset strengths were unchanged relative to `e9fc7b1`. / 凌晨的超预算路径把原帧空间放大持续限制到1.25倍、再到原始尺寸，只在配置重置后恢复；退到原始时，即使选择匹配屏幕也不再执行MetalFX放大。影响范围为插帧与放大目标组合，不能据此解释默认原始尺寸流畅预设或关闭插帧的原生增强变差；超分器、锐化常数与预设强度相对前一晚未变。

**Repair / 修复.** Remove this persistent spatial cap for every interpolation engine and preserve the selected source-frame target plus the pre-existing low-latency viewport bound. Low still permits bounded inference-size adaptation; High/Medium keep their inference limits. Generated frames retain their existing lightweight final resize, Force retains cost/deadline guards, and diagnostics now include the actual source enhancement size and selected method. Presets remain 0.55/0.80/1.00. / 所有插帧引擎取消持续空间降档，保留原帧所选放大目标与既有低延迟可见区域限制；低档仍可有界调整推理尺寸，中高档保留推理上限；生成帧仍采用既有轻量最终缩放，强制仍受成本与期限限制，诊断增加实际原帧增强尺寸与所选方式；预设强度保留0.55／0.80／1.00。

**Checks / 检查.** Capture compatibility passed, including eight target-size assertions and the existing preset/state matrix. Interpolation policy passed 372 checks. Localization passed 284 keys per locale, 568 UI bundle lookups and four permission lookups. The native MetalFX fixture passed 20 alternating size calls, resource reuse and RGB readback. / 采集兼容回归通过，含8项目标尺寸断言与既有预设／状态矩阵；插帧策略372项通过；中英文各284键、568次界面包查询和4项权限查询通过；原生MetalFX夹具20次交替尺寸、资源复用及RGB读回通过。

**Native synthetic probes / 原生合成源检查.** High 1080p, strength0.80, Match Display, Force and low latency off preserved MetalFX3024×1701 across all seven steady samples under 929 injected overload decisions. A separate Flow Beta, strength0.55, low latency on, Follow and repeated60 FPS source (30 FPS unique content) preserved the same target in seven samples under 942 injected overload decisions; the existing 2× gate passed 7/7 windows (source30.00 + generated30.14 FPS), complete-pair ordering passed, and disable/minimize/restore checks passed. These use the production renderer with a test-only budget injection; the injection is absent from release builds. / 高1080p、强度0.80、匹配屏幕、强制、关闭低延迟，在929次注入超预算决定下7个稳定采样均保持MetalFX3024×1701；另一轮光流Beta、强度0.55、开启低延迟与跟随、60帧重复输入内含30帧唯一内容，在942次注入下7个采样均保持同尺寸，既有2倍门槛7/7通过（原帧30.00＋生成30.14帧），完整帧对顺序、关闭及最小化恢复检查通过。夹具使用正式渲染器与仅测试编译的预算注入，Release不含注入。

**Negative control and package / 反向对照与构建.** Running the previous renderer with the same test-only overload hook failed the new assertion: expected3024×1701, got native/Original+Sharpen. The fixed renderer passed both probes. Release arm64 build120 packaged successfully; a separate preview120 identity passed strict local ad-hoc signature verification without a certificate/keychain. It was not launched or installed over stable116; the installed executable hash remained unchanged. / 同一超预算注入下，旧渲染器在新断言失败：应为3024×1701，实际退到原始／原始＋锐化；修复版两轮通过。120 arm64 Release打包完成，独立preview120身份的临时签名严格核验通过，未用证书／钥匙串；未启动该测试包或覆盖稳定116，已安装可执行哈希不变。

**Limit / 边界.** These checks establish stable processing dimensions and synthetic presentation, not game-detail preference, motion artifacts, HDMI latency or sustained real-device throughput. Full source enlargement costs more than the removed native-size cap. No new Store/iPad or fitted-window acceptance is claimed. / 检查证明处理尺寸稳定与合成源呈现，不能代替真实游戏细节观感、运动瑕疵、HDMI延迟或长期采集吞吐验收；完整原帧放大比已取消的原始尺寸回退更耗GPU，未新增商店／iPad或贴合窗口验收结论。

## Temporary signing and source-choice follow-up — builds 118/119, 2026-10-08 / 临时签名与窗口选择补充

With explicit user authorization, build118 received a complete ad-hoc bundle signature (no certificate or keychain), then a separate local test identity to avoid sharing the installed app's recording identity. After authorization/restart, this isolated build enumerated sources and visibly captured the temporary TextEdit document. This supersedes the earlier recording-access blocker; it does not establish that the same-identifier preparation app can retain the stable app's authorization. / 用户明确允许后，118补完整临时包签名，不使用证书或钥匙串；独立测试身份避免与已安装版共用录屏身份。授权重启后可枚举窗口，并实看临时文本编辑文档的采集画面。此前录屏访问阻塞已在隔离包解决，不代表同标识准备包能沿用稳定版授权。

During interaction checks, the computer-use service repeatedly reported external window changes and the test process exited normally according to AppKit logs; no new crash report was found. Actual fitted overlay activation, alignment, mouse pass-through, resize and exit cycles are still unverified. A brief undisturbed desktop interval was requested for those checks. / 操作时界面服务反复报告窗口变化，测试进程日志显示正常退出，未发现新的崩溃报告；贴合进入、对齐、鼠标穿透、缩放和进出循环仍未核验，已请求短时间保持测试桌面不受干扰。

Source inspection exposed automatic fallback to another window when a selected source disappears from enumeration. Build119 removes this fallback, stops restoring numeric window IDs across launches, and adds an explicit unselected picker value. Release arm64 packaging and strict ad-hoc signature verification passed for the separate local preview119 bundle. The window-capture CPU policy suite passed 13 checks. The localization suite initially failed because its scanner did not decode the multiline help key's escapes; it was repaired with four decoding checks and rerun. These CPU/build checks do not certify native interaction or game performance. The installed stable116 executable remains unchanged. / 代码检查发现原窗口不在枚举结果时会自动换采其他窗口；119取消该回退和跨启动数字窗口ID恢复，增加明确未选占位。独立119包Release编译、临时签名严格核验通过，窗口CPU策略13项通过；本地化首次因测试未解析多行帮助键转义而失败，修正并补4项解析检查后重跑。CPU／构建检查不代替原生交互或游戏性能验收；已安装116哈希不变。

## Fitted-window candidate — build 118, 2026-10-08 / 贴合窗口候选

**Build and static checks / 构建与静态检查.** Release arm64 preparation build 0.2.0 (118) compiled and packaged successfully, with valid plist/resource tables. All 16 new overlay/status/source-description keys exist in both Chinese and English tables. `git diff --check` passed. The installed stable build116 executable hash remains unchanged. No certificate, keychain, bundle-signing, sandbox or Store-upload operation was performed. / 118 的 arm64 Release 独立准备包编译打包成功，plist 与资源合法，16个新增键中英文齐全，差异空白检查通过；已安装116哈希不变，未操作证书、钥匙串、应用包签名、沙盒或商店上传。

**Observed UI / 已观察界面.** Capture settings expose the experimental entry and localized instructions for Mac-window sources. With recording access denied, the fit button stays disabled and the reason remains visible. Adding the preparation app in system recording settings and restarting did not make ScreenCaptureKit enumeration succeed; the installed stable app still enumerated/captured a window with its existing authorization. Read-only signature inspection of the preparation app reports a linker-signed executable with no bound Info.plist or sealed resources. A complete local bundle signature is the next proposed diagnostic step, subject to the user's earlier no-signing restriction. / Mac窗口设置显示实验入口与中文说明；拒绝访问时按钮禁用且保留原因。系统设置添加准备包并重启后仍无法枚举窗口，已安装稳定版使用现有授权仍能枚举／采集。只读检查显示准备包仅有链接器签名，Info.plist未绑定、资源未封存；下一诊断步骤拟补完整本地包签名，须遵守用户先不处理签名的限制。

**Not accepted yet / 尚未验收.** Actual overlay alignment, mouse pass-through, move/resize, exit cycles, dialogs and minimize/close could not be exercised in build118 without recording access. These checks are pending, not passing. No game compatibility, GPU/energy improvement, latency, sustained FPS or sandbox-runtime result is claimed. Stable device-source selection and audio-off state were restored after the permission comparison. / 118未取得录屏访问，贴合位置、点击穿透、移动缩放、重复退出、弹窗及最小化／关闭尚未实测，不计通过；未声称游戏兼容、GPU／功耗收益、延迟、持续帧率或沙盒运行结果。授权对照后已恢复设备来源及关闭音频状态。

## Panel motion follow-up — build 116, 2026-10-08 / 面板动效补充

The floating controls use a 10pt rise and 0.98→1 scale with a 0.22s fade on opening, and a 0.14s exit. The shared card preserves its height while content changes, then animates to the newly measured height over 0.20s; there is no zero-height reset. A cancellable sequential fade replaces the old content before revealing the new controls, resets each panel's scroll position, and disables outgoing controls during the switch. Reduce Motion removes translation/scaling and animated height changes. / 浮层打开时上浮10pt、轻缩放并淡入0.22秒，关闭0.14秒；切换保留外框高度，再按新内容0.20秒调整，不清零。可取消的顺序淡出／淡入避免新旧控件交叠，切换后滚动回顶部，过渡期旧控件不可操作；减少动态效果时取消位移、缩放和高度动画。

Build116 compiled, signed and installed with build115 retained. Native clicks inspected enhancement→colour→settings, Escape dismissal and enhancement reopening: correct contents and controls were present, card width/bottom alignment stayed consistent, and scroll indicators remained hidden. These checks establish the final interactive states, not a frame-by-frame motion recording, measured animation FPS, a live GPU performance rerun or another Astra review. / 构建116编译、签名安装并保留115；原生点击检查画质→色彩→设置、Esc关闭及重新打开，内容控件正常、卡片同宽同底边、滚动条隐藏。此记录验证交互终态，不冒称逐帧动效录像、动画帧率测量、实时GPU性能复测或新的Astra终验。

## No-device startup follow-up — build 115, 2026-10-08 / 无设备启动补充

Automatic video selection now only restores or chooses external USB inputs. Built-in and wireless cameras remain manual choices; a saved camera no longer becomes the startup fallback, and capture-device disconnection does not open one. Both the initial discovery and window→device source selection use the same rule. The empty video picker has an explicit localized unselected value. / 自动选择只恢复或选择外接USB输入；内置及无线摄像头仍可手选，但保存过的摄像头不再作为启动默认或采集设备断开后的回退。初始发现和窗口→设备切换共用该规则，未选视频输入有明确本地化占位。

Build 0.2.0 (115) compiled, signed and installed; the previous build114 bundle was retained. With the capture device absent, the old app showed the MacBook camera selected; restarting build115 showed “Select video input” with no video input selected and recording disabled. This is a native no-device startup observation, not a new interpolation performance test or a renewed Astra acceptance of build115. / 构建115编译、签名并安装，保留114；采集设备未连接时旧版本选中MacBook摄像头，重启115后显示“选择视频输入”、未选输入且录制禁用。本项是原生无设备启动观察，不代替新的插帧性能测试或构建115的Astra终验。

## Final local closeout — build 114, 2026-10-07–08 / 本机最终收尾

This section supersedes earlier candidates for the bounded closeout requested by the user: one repair round, regression tests, Astra acceptance and a GitHub commit/push. It does not retroactively mark the earlier long gameplay checklist complete. / 本节替代早期候选构建，验收范围按用户最终要求收敛为集中修复、回归测试、Astra终验及GitHub提交推送；不将历史长时间游戏清单追认为全部完成。

**Source and package / 源码与交付包.** Build 0.2.0 (114) was built from `e9fc7b1` plus the production changes in this closeout commit, on an Apple M5 Max with a 120 Hz display. Build 114 adds only the slow-content guard to build 113's High-tier scheduling lead; other interpolation paths are unchanged. Both packaged and installed executable SHA256 equal `e5f1dd2266a11b6d2c063dc00d7021770ac580a24d2850b8420e1cac492259ea`; strict signature verification passed. Earlier installed candidates were retained locally. This remains a local development bundle, not Store distribution. / 构建114来源为`e9fc7b1`加本收尾提交中的生产改动；相对113仅新增High档调度余量的慢内容限制。打包与安装二进制哈希一致、严格签名核验通过，旧候选保留；仍为本地开发包。

**Repairs / 修复.** Queued source endpoints preserve their pair's first-copy timestamp and uniqueness instead of being reclassified against a newer capture mailbox. Exact repeats compare with the completed unique reference. High-tier slow content receives one display refresh of scheduling lead. Measured overload reduces spatial processing consistently for endpoints and fallbacks before abandoning interpolation; High/Medium keep their inference resolution. Force continues successful attempts after the available adjustments are exhausted, retaining measured costs; genuine GPU errors and presentation deadlines still bound recovery. A zero-generated readout shows its real reason rather than an old interpolation target. The strength track and pickers share their width, and the audio meter/percentage reserve fixed widths. / 排队端点保留帧对时间与唯一性，重复帧按已完成的唯一参考比较；High慢内容增加一刷新调度余量；超预算优先一致减少空间处理，High/Medium不偷偷降低推理分辨率；强制模式到调整下限后保留实测成本继续尝试，真实GPU错误和呈现期限仍生效；生成0时显示实际原因；增强轨道与选择框同宽，电平条及百分比固定宽度。

| Check / 检查 | Evidence / 证据 |
| --- | --- |
| Build 114 Quality, 60 capture / 30 unique content, screen target, strength 0.80, Follow + Force / 画质优先 | PASS: steady 7/7 windows, restart 6/6, about 30 source + 30 generated = 60 presented FPS; working size stayed 1920×1080. Steady and restart interval P95 16.667 ms; complete pairs 210/180; activity probe 120 samples, missing 0, mismatch 0. Quality spacing gate was strengthened to 1.35 slots. / 稳定及重启窗口全部通过，保留1080p推理，间隔和实际配对通过。 |
| Build 114 Smoothness, native target, strength 0.55, Follow + Force / 流畅优先 | PASS: steady 7/7, restart 6/6, about 30 source + 30 generated FPS; complete pairs 209/179; activity 120 samples, missing/mismatch 0. Steady interval P95 16.667 ms; restart P95 25.000 ms remains within the unchanged 1.6-slot Flow gate. Uniform spacing after every restart is not certified. / 重启后仍有25ms尾部，未放宽原光流门槛，不认证所有间隔均匀。 |
| Build 114 forced High at unique 60 FPS / 高档真实60帧压力 | PASS for continuous attempts only: all checked steady ticks 6–12 presented generated frames (33–38 FPS), actual output 80–87 FPS, working size 1920×1080; disabling returned generation to 0. Measured pair cost about 20–21 ms against a 15 ms budget. This is explicitly **not a 120 FPS throughput pass**. / 持续尝试通过，超预算不再反复停两秒；并非稳定120通过。 |
| Build 113 unchanged Flow path, 60 capture / 20 unique content, 3× / 三相位 | PASS: steady 7/7, restart 6/6, source about 20 + generated about 40 = 60; two intermediate phases per pair and P95 16.667 ms verified. Follow off/on preserved engine and Force and changed the pairing basis. This does not implement arbitrary 20–30→constant60 resampling. / 两中间相位通过，跟随切换保留引擎和强制；不代表任意波动恒60。 |
| Build 113 unchanged callback recovery / 回调故障恢复 | PASS: endpoint evidence, lost blank presentation callback, and lost drawable presentation callback fixtures completed normally; expired work retires without clearing newer evidence. / 端点证据、清屏和drawable回调丢失测试正常结束，过期工作不覆盖新证据。 |
| Build 114 window and recording fixtures / 窗口与录制夹具 | PASS: real ScreenCaptureKit window fixture 26 checks (282 animated frames, 1600×1064 BGRA, increasing PTS; static content settled); window policy 13 checks; all 11 recorder fault-injection scenarios. These are not a new real-game recording or audible source acceptance. / 真实窗口采集、策略及录制故障场景通过，不冒称新游戏录制试听。 |
| CPU and localization / 策略与翻译 | PASS: capture compatibility, interpolation policy 372 checks, content cadence 39 checks, capture frame-rate policy 21 checks and configuration revision; both locales 264 keys with no duplicates, 36 format signatures, 126 source references, 528 bundle UI lookups and 4 permission messages. / 预设、配置、源代际及策略关联测试通过，中英文资源检查通过。 |
| Installed build 114 UI / 安装包交互 | Native enhancement → Smoothness switched interpolation off → on, restored the respective 1.00/screen and 0.55/native settings, and displayed the disabled interpolation-quality field explicitly. The aligned strength track and compact audio meter were inspected in the native UI. Actual Jemdo 1080p60 HOME-menu signal resumed with generated presentations. / 原生→流畅恢复正确开关及参数，关闭档明确显示；轨道和声音布局实看，真实采集恢复生成帧。 |

Reproduction uses `Scripts/test-preview-interpolation-display.sh`: Quality flags `MONIVIEW_TEST_QUALITY=1`, `MONIVIEW_TEST_TARGET=screen`, `MONIVIEW_TEST_WINDOW_WIDTH=1512`, `MONIVIEW_TEST_WINDOW_HEIGHT=850`, `MONIVIEW_TEST_FPS=60`, `MONIVIEW_TEST_REPEAT=2`, `MONIVIEW_TEST_FOLLOW=1`, `MONIVIEW_TEST_FORCE=1`, `MONIVIEW_TEST_STRENGTH=0.8`, `MONIVIEW_REQUIRE_2X=1`, `MONIVIEW_TEST_RESTART=1`. Flow uses `MONIVIEW_TEST_FLOWBLEND=1`, native target, strength 0.55 and `MONIVIEW_TEST_SWITCH=1`; the three-phase run uses repeat 3. The separate overload probe uses High, native, unique60 and `MONIVIEW_TEST_FORCE_CONTINUOUS=1`, without a throughput gate. / 可按以上环境参数复现；压力测试只检查持续尝试，不能混作吞吐验收。

**Limits / 边界.** Build 114 has no fresh prolonged subjective 30 FPS gameplay verdict; the current live console was on its HOME menu. No claims are made for stable High 60→120, HDMI end-to-end latency, arbitrary variable-rate fixed60, all capture devices, Store/iPad readiness or completed long playback/audio acceptance. Earlier negative results below remain visible as historical evidence. / 最终包尚无新的长时间30帧游戏主观结论；当前真机为主机菜单。上述性能与平台边界保留，历史失败结果不抹除。

**Final review / 终验:** Astra's read-only final review returned **PASS for this bounded local scope**, with no blocking P1/P2; it approved commit/push and closing this round. The review does not broaden the hardware or gameplay claims above. / Astra只读终验给出本轮限定范围**PASS**，无阻塞P1/P2，同意提交推送并收尾；不扩大上述硬件或游戏画质认证边界。

This is a scoped development acceptance record, not a release or a certification of every capture card/Mac. No main merge or release was performed. / 本记录是开发阶段的有限验收，不代表所有采集卡或 Mac 认证通过；未合并 main、未发布 release。

## Integration / 集成

PR1–8 were all OPEN at inspection, independently based on main `e3b6d63`. Their current heads were integrated once, without force pushing or replacing their branches. / 核查时 PR1–8 均未合并，独立基于同一 main，本地只整合一次，未强推或改写原 PR 分支。

| PR | Integrated merge / 集成提交 | Current PR head / 核查 head |
| --- | --- | --- |
| 1 | 087727f | f7c5dd741c474b09a2488cf7da7f4f540f504f5b |
| 2 | 86d4c82 | 537f442a31c332b357f3196a34427d73b52a2459 |
| 3 | b152d4b | f9191823a654beb63dd452288572084fac59d018 |
| 4 | 37370e7 | f017b5666d33a74be4aa8fc7098f16d024d2ba58 |
| 5 | 537efae | 1ea923f23b8db1afcda3eae8343e87663088d5d0 |
| 6 | 052ef4c | 6ab159f260658497e780e222cb89392b24c8de6a |
| 7 | be842ce | 024ac4f8c905fcfacb8e6e2b463396c7381deb89 |
| 8 | 402b905 | 75dc8c55b580c2d3e538629e73bd2aada9d6877f |

Corrections on the integration branch / 集成分支修复：

- `e3924e9` — AI pools, shader write usage, RGB channel order, top-down rows, render-task error handling, GPU resource lifetime and retry wakeups. Changes `AIUpscaler`, `PreviewLayerView`, native GPU fixture/script. / 修复实际 AI 黑屏、偏色、颠倒及重试。
- `8bbcff5` — recorder commit failure cleanup plus compile-only fault hooks and tests. Changes `CaptureRecorder`, recorder fixture/script. / 修复提交失败临时文件残留，增加实际 writer 故障注入。
- `c4ba1cf` — direct device format ordering after session negotiation, exact rate priority, non-USB default discovery, final output-format checks and audio rollback. Changes `CaptureManager`. / 修复格式回退与输入协商。
- `e23a3fa` — 1080p processing target, explicit unavailable-AI UI fallback and compatibility tests. Changes settings model/view, bilingual strings and tests. / 新增 1080p 处理目标与回退显示。
- `fff6d96` — hidden-by-default status and separate enhancement-label preference. / 状态默认隐藏，增强标签独立开关。
- `4eecbd8` — audio choices are persisted only after successful configuration; failed choices retain saved disconnected-device preferences. / 音频配置成功后才保存偏好。

Original work was protected before edits. The first merges occurred in the existing integration checkout; final source/build checks use a separate validation worktree. / 修改前保留了工作区备份；初次整合位于已有集成检出，最终源码与构建复核使用独立验证 worktree。

## Actual environment / 实际环境

- Apple M5 Max, 128 GiB memory; macOS 27.0.1 (26A434).
- Apple Swift 6.2.4 (`swiftlang-6.2.4.1.4`), macOS SDK 26.2; arm64 app, deployment target macOS 14.
- Jemdo Video UVC and matching audio input. Tested actual buffers: 420v at 1920×1080, 1280×720 and 640×480. Advertised maximum USB capture observed: 1920×1080 at about 60.00024 FPS; no 4K capture choice was advertised. / 实际 USB 采集上限为设备上报结果，不依据 HDMI 4K 宣传推断。
- Built-in display backing store observed at 3024×1964; window/fullscreen exercised. No second display or second Mac/card available. / 已用内置显示器，未覆盖第二显示器、其他 Mac 或采集卡。

## Commands executed / 实际执行命令

| Command | Result / 结果 |
| --- | --- |
| `swift --version` | Apple Swift 6.2.4 |
| `xcrun --sdk macosx --show-sdk-version` | 26.2 |
| `./Scripts/test-audio-buffer.sh` | Passed limits, ordering, invalid input and reset / 通过 |
| `./Scripts/test-configuration-revision.sh` | Passed supersession and concurrent advancement / 通过 |
| `./Scripts/test-recorder-faults.sh` | All 11 native writer fault scenarios passed / 11 场景通过 |
| `./Scripts/test-capture-compatibility.sh` | Passed fractional/discrete/variable rate, format priority and target rules / 通过 |
| `./Scripts/test-ai-gpu.sh` | Three native 720p→1080p GPU cycles passed with Metal API Validation / 三轮通过 |
| `swift build` | Passed Apple SDK build / 通过 |
| `swift build -c release` | Passed Apple SDK release build / 通过 |
| `./Scripts/build-app.sh` | arm64 app built; signature and resources verified / 打包通过 |
| `plutil -lint Resources/en.lproj/Localizable.strings Resources/zh-Hans.lproj/Localizable.strings` | Both OK / 双语均通过 |
| `open build/MoniView.app` | Native UI and real capture exercised / 原生 UI、真实采集 |
| `swift build -Xswiftc -DMONIVIEW_DISABLE_AI` | Passed / 通过 |
| `MONIVIEW_DISABLE_AI=1 ./Scripts/build-app.sh` | Packaged and opened; 1080p60 spatial fallback exercised / 实际回退包通过 |
| Thread Sanitizer revision test, default and explicit macOS 14 deployment | Both terminated with exit 139 before test output; sanitizer acceptance remains unverified / 两次均启动失败，不能计通过 |
| `git diff --check` | Passed / 通过 |

Helper/native fixtures are not substitutes for physical device tests. The recorder fixture currently emits two AVAsset track-loading deprecation warnings; these are not build failures. / 合成测试不替代真机，测试读取轨道 API 的两条弃用警告不属于编译失败。

## Observed acceptance / 已覆盖

- Real resolution switches 1080p↔720p and 1080p↔480p; 30/60 selection at 720p/480p and restoration to 1080p60. Verified actual delivered size and timing rather than just dropdown text. Audio reconnect restored the requested video format. / 核查实际缓冲与帧率，不仅看菜单。
- Real 1080p60 short recording: 32.766667 s H.264, 1966 video frames; 48 kHz stereo AAC duration 32.769958 s. Full decode completed without reported errors. This is not a clap/speech sync measurement or a long-run drift test. / 短录可完整解码，不等于外部音画同步或长期漂移验收。
- PNG command via Command-S: 1920×1080 source image saved; repeated command and cancellation exercised. Source snapshot/settings are captured before the save panel by code review. / 已保存源尺寸、重复与取消；命令时刻冻结逻辑已审查。
- AI 720p→1080p: real picture restored after fixing black output and vertical inversion. Synthetic GPU reads red/green/blue/gray centers accurately across three warmup/retirement cycles, with nonzero image origin. Actual 1080p AI selection falls back to MetalFX on this machine. / 真机画面方向恢复、合成读回正确；本机 1080p 不使用该 AI 模型。
- Recorder injected brief stall, sustained stall beyond 2 s media budget, ordered recovery, stop-tail recovery, permanent stall deadline, video-only, repeated sessions, failed-start reuse, same-name failure protection, successful replacement, injected commit failure and concurrent-start rejection. Sustained case received 260 PTS, dropped the oldest 157, accepted remaining 103 in order. Stop deadline completion observed at 2.02 s. / 故障注入为合成媒体进入真实 AVAssetWriter，确实覆盖不就绪分支。
- Status and enhancement visibility toggles; fullscreen/window layout and the five-entry controls; packed non-AI fallback. / 显示开关、窗口/全屏及回退包。

## AI usefulness and compatibility / AI 是否有用、兼容性边界

The model runs real inference and produces a larger buffer. It does not convert 720p input into native 1080p/4K source detail, does not interpolate FPS and is not guaranteed to improve every game scene. This machine supports a 1.5× factor for 720p; a 4K target or Match Display does not make that AI model produce 4K. Larger output may instead use MetalFX/Lanczos. Use native 1080p60 when the card offers it; reduce capture resolution to enable AI only for a measured benefit, not just the AI label. / 有真实推理与更大缓冲，但不能保证游戏画质收益；优先原生 1080p60，避免为 AI 标签主动损失源细节。

Capture formats and precise rates are enumerated per device; output types are rechecked after the format changes. Match Display resolves current backing-store dimensions on redraw and low-latency mode caps work to visible size. Unsupported AI falls back. These policies improve adaptability without certifying unknown drivers, USB bandwidth, GPU throughput or thermal behavior. Same-size FourCC choices remain automatically selected rather than exposed as another control. / 每设备动态枚举与协商，每次重绘按当前显示器计算；不保证未知驱动、带宽或性能，维持界面简洁。

No before/after latency benchmark is claimed. GPU completion/software callback intervals exclude HDMI transport, card internal buffering and screen presentation. / 没有同条件前后性能对照，不宣称加速；软件计时不等于 HDMI 总延迟。

## Not verified / 尚未验证

- Other cards/Macs/GPUs, physical 4K USB capture, 59.94/120 FPS hardware signals, portrait inputs and cross-display rendering.
- Long-duration sync/drift, audible head/tail listening against visible clap/beat, unplugging devices during recording, actual disk exhaustion and recording-while-quit.
- Real gray ramps/color bars, quantified quality comparison, HDR/10-bit/wide-gamut fidelity and extended GPU memory/thermal trends.
- Fault-injected capture/audio switch rollback and pixel-format-list changes on another driver (reviewed, not physically exercised).
- Entire native app under Thread Sanitizer; older macOS/Apple toolchain and Intel hardware; signed/notarized or sandbox App Store acceptance.
- Full PNG same-name/error/frozen-setting matrix; always-on-top behavior/persistence across panels, failure to enter fullscreen and multiple Spaces.
- iPad target or hardware acceptance. Existing platform boundaries are preserved; the Mac app is not already universal.

以上缺口均不计通过，保留在后续验收清单。/ These gaps are deliberately not marked passed.

## Final deployment / 最终部署

At the integrated revision, all five native scripts, debug/release builds, explicit non-AI build/package, and bilingual string lint were rerun in the independent validation worktree successfully. The ordinary AI-capable arm64 bundle, version 0.2.0 (3), was installed in Applications after backing up the old bundle. Signature verification passed; installed and validated executable SHA-256 hashes matched. Native UI showed an upright real UVC picture, 1920×1080 input, connected Jemdo audio with a live meter, and both status-label settings off. This is a local development deployment, not an App Store release.

集成修订已在独立 worktree 重跑五个原生脚本、debug/release、显式非 AI 构建/打包及双语 lint，通过后安装普通版 0.2.0 (3)。旧包已备份，签名核查通过，安装与验证可执行文件哈希一致。界面核查真实画面方向、1080p 输入及有电平的 Jemdo 音频，状态与增强标签开关关闭；这是本地开发部署。

## References / 参考

- [Apple: runtime super-resolution configuration](https://developer.apple.com/documentation/videotoolbox/vtlowlatencysuperresolutionscalerconfiguration)
- [Apple: available video pixel formats](https://developer.apple.com/documentation/avfoundation/avcapturevideodataoutput/availablevideopixelformattypes)
- [Apple: machine-learning video effects](https://developer.apple.com/videos/play/wwdc2025/300/)


## Experimental interpolation follow-up — 2026-10-06 / 实验性插帧补充

Hardware remained Apple M5 Max; macOS 27.0.1 (26A434), Apple Swift 6.2.4, macOS SDK 26.2. The built-in display was configured to ProMotion and the native fixture reported a current 120 Hz limit. / 同一 M5 Max，内屏设为 ProMotion，测试时当前上限为 120 Hz。

### Measured native window / 原生窗口测量

A 39-second run of `MONIVIEW_REQUIRE_120=1 MONIVIEW_TEST_FPS=60 ./Scripts/test-preview-interpolation-display.sh` used synthetic SDR Rec.709 420v 1920×1080 input, a 960×540-point native window with 1920×1080 drawable, Smooth mode, no extra sharpening and original output target. The 30 one-second acceptance windows all had at least 57 distinct source and 57 generated presentations. Actual presented spacing averaged **8.396 ms**, P95 **8.333 ms**. Drawable acquisition P95 was **0.071 ms**, maximum **2.726 ms**. Processing adapted down to **640×360**; source endpoints stayed 1920×1080. This is a narrower result than native-1080p interpolation or real UVC game acceptance.

39 秒测试使用合成 SDR 输入及真实窗口；30 个一秒验收窗口均达到每秒至少 57 张不同原帧及 57 张实际生成呈现。呈现间隔均值 **8.396 ms**、P95 **8.333 ms**；获取 drawable 的 P95 **0.071 ms**、最大 **2.726 ms**。中间帧自适应降为 **640×360**，原帧仍为 1080p，不能说成原生 1080p 插帧或真实 UVC 游戏验收。

Earlier strict runs failed the cadence checks; a 20%-per-slot margin repeatedly triggered a two-second cooldown despite inexpensive native endpoints. The revised policy keeps a 10% single-slot deadline margin and 20% for the entire midpoint-plus-endpoint cycle. The same strict check then passed. Timing-scope changes alone are not an end-to-end latency improvement. Subsequent review fixes preserve a successful midpoint's endpoint during soft overload and run callback-loss recovery before the latest-input guard; input-cleared fault recovery passed. The above strict run preceded those two boundary fixes; its numbers are not an assertion of a second strict run at the final commit.

早期 strict 测试失败；原帧较轻时，单槽固定 20% 余量反复触发冷却。改为单槽保留 10%、完整配对周期保留 20% 后，原验收条件通过。统计口径调整不等于总延迟改善。随后审查修复软超预算保留配对端点、无输入时仍检查回调失联；清空输入的故障测试通过。上述 strict 数字产生于这两项边界修复之前，不伪称最终提交已再跑一轮 strict。

### Executed regression / 实际回归

- Pure policy: **177 checks passed**, including fractional cadence, portrait/even sizing, adaptive limits and pair-cost rejection.
- Capture compatibility/history, audio FIFO and configuration revision tests passed.
- All **11** native writer fault scenarios passed again, including forced not-ready, sustained overflow, tail draining, replacement protection and commit failure.
- Native interpolation GPU fixture passed all **10** color/range/metadata/orientation paths and warmup cancellation/retained-resource checks under Metal API Validation.
- Spatial scaler GPU fixture passed **20 alternating calls with exactly two resource entries**, plus pending-evicted-entry readback under Metal API Validation.
- Native AI spatial fixture passed **three** color/orientation cycles under Metal API Validation.
- Lost-presented-callback tests passed with input stopped and again with input cleared; old layers retire without recycling outstanding tokens.
- Apple SDK debug/release and explicit non-AI debug/package builds passed; both localized strings linted successfully.

原生窗口的普通 smoke（包含最小化／恢复）与 strict 120 分支不同；strict 分支不执行最小化／恢复，不能用其通过结果代替该项验收。

### Remaining acceptance / 剩余验收

The Mac locked during final bundle UI acceptance. The new bundle was observed waiting for camera authorization before lock. Real UVC 1080p60→120, final-commit strict rerun, 720p/physical 4K temporal inputs, combined 2K/4K/Match Display throughput, moving game artifacts, long-term thermal/memory behavior and cross-display refresh are not accepted by these results. Prior base-branch UVC/AI observations above remain base-version evidence. / 最终界面验收途中锁屏，新包此前在等摄像头授权；上述缺口不计通过，之前稳定版本的真机结果不能挪作新插帧版证明。

The feature remains experimental and off by default. Source recording/PNG do not include generated temporal frames; independent AI spatial enhancement is suspended during interpolation while its preference is retained. Lowest interactive latency still means interpolation off. / 功能默认关闭、保持实验性；录制／PNG 不含生成时间帧，插帧时暂停独立 AI 超分并保留偏好，最低交互延迟仍应关闭插帧。

### Follow-up deployment / 本轮部署

The ordinary AI-capable arm64 development bundle **0.2.0 (10)** was installed in Applications after preserving the previous bundle. Strict codesign verification passed and the installed/packaged executable SHA-256 matched (`2ed671eaecdcc0530f350e2219e4b441438c224628a373ff3701a328363fef5e`). The Mac remained locked, so the installed bundle has not received final UI/UVC acceptance. / 普通 AI 版已备份后安装，签名和可执行文件哈希核对通过；锁屏限制下，安装后的最终界面与 UVC 验收仍未完成。这是本地开发部署，不是商店或公开 release。

## Efficient fallback follow-up — 2026-10-06 / 流畅档回退优化补充

### Real input baseline / 真实输入基线

After unlock, build 10 displayed upright Jemdo 1920×1080 approximately 60 FPS input with live audio. Display Settings was found at fixed 60 Hz, then changed through the native UI to ProMotion; the app reported a 120 Hz maximum and display-link period. At default 1512×982-point display resolution, the actual capture buffers were 420v but lacked YCbCr matrix, color primaries and transfer-function attachments. The renderer correctly used its Core Image conversion fallback rather than assuming Rec.709 metadata.

解锁后 build 10 可显示方向正确的真实 Jemdo 1080p60 画面和音频电平。系统起初为固定 60 Hz，通过原生设置改为 ProMotion 后，程序报告上限和显示链路为 120 Hz。内屏默认 1512×982 点；采集缓冲为 420v，但缺少矩阵、原色和传递函数附件，因此走 Core Image 转换回退，不伪造 Rec.709 元数据。

With Match Display (about 2300×1294 visible output), Vivid color and enhancement strength 1, Clear interpolation exceeded its processing gate and Smooth adapted to 640×360 yet still mostly fell back to source frames. Selecting original output, Natural color and strength 0 also did not establish 120 FPS in build 10. These are failed real-input observations, not an accepted before/after performance comparison. / 匹配屏幕、鲜艳和增强强度 1 时，清晰档超预算，流畅档降到 640×360 后仍主要回退原帧；改为原始目标、自然和强度 0 也未在 build 10 建立 120 FPS。不能把这组观察报告为已通过或同条件前后加速对照。

### Changes and executed checks / 修改与已执行检查

Smooth now uses faster affine input resampling when conversion fallback is required, and generated midpoints use one final resize instead of intermediate MetalFX/Lanczos enlargement. Original source rendering and Clear's Lanczos input path remain intact. This is a resource/quality tradeoff; fine moving details can soften or alias. The general enhancement badge remains tied to the source pipeline, with temporal dimensions/counts reported separately. / 流畅档转换回退改用较轻的仿射缩放，中间帧只做一次最终缩放；原帧和清晰档路径保留。该取舍可能使运动细节模糊或产生锯齿，不等于画质认证；空间标签与插帧数据分开。

- `./Scripts/test-frame-interpolator-gpu.sh`: all **11** color/range/orientation/lifetime cases passed with Metal validation, including the new fast nonzero-origin 1920×1080→640×360 fallback. / 11 场景通过。
- `MONIVIEW_REQUIRE_120=1 MONIVIEW_TEST_FPS=60 MONIVIEW_TEST_METADATA=missing ./Scripts/test-preview-interpolation-display.sh`: **PASS**, **29/30** one-second acceptance windows met source/generated thresholds over 39 seconds. Actual presented spacing mean **8.420 ms**, P95 **8.333 ms**; drawable acquisition P95 **0.078 ms**, max **2.621 ms**. Input was synthetic 1920×1080 420v without color metadata, drawable 1920×1080, Smooth working size 640×360, original target and no extra sharpening. This includes the endpoint/watchdog and current rendering changes; it is still not real UVC acceptance. / 缺元数据合成输入 strict 通过，29/30 达标；已覆盖当前渲染及端点／恢复修复，但仍不是实际采集卡验收。
- Policy **177** checks, audio FIFO, configuration revision, capture compatibility and all **11** native writer fault scenarios reran successfully. Ordinary and explicit non-AI Apple SDK debug/release packaging and bilingual strings lint passed. / 上述非图形回归与构建通过。

### Pending physical acceptance / 仍待真机验收

The optimized build 12 opened but waited for camera authorization after its ad-hoc signing identity changed; the Mac then locked. It was quit before further isolated GPU work. New-bundle real UVC 1080p60→120, combined 2K/4K/Match Display throughput, motion quality, long-term thermals and other cards/displays remain unverified. The package does not change macOS camera permissions or weaken signing requirements. / 优化包 build 12 打开后因 ad-hoc 签名变化等待摄像头授权，随后锁屏；在继续离屏 GPU 测试前退出。新版真实 UVC120、各放大目标吞吐与运动画质等未验收，不修改系统权限或弱化签名要求。

### Optimized deployment / 优化版部署

The same production code was packaged as the ordinary AI-capable arm64 **0.2.0 (13)** and installed in Applications after backing up build 10. Strict signature verification passed; packaged and installed executable SHA-256 matched (`cc331ce9f1c631444b6c99e04dc377eaff0e583d471d934cf864f971b7fd3e9b`). Because the Mac remained locked, the new installation has not been launched or accepted on real UVC. The last UI benchmark selections (Smooth, original target, Natural and strength 0) have not been restored through the UI. / 普通 AI 版 build 13 已备份旧包后安装，签名与哈希一致。锁屏下未启动或完成真实采集验收；上次界面测试的流畅、原始目标、自然和强度 0 设置还未通过界面恢复。

## Joint temporal/spatial API experiment — 2026-10-06 / 联合时间与空间接口实验

An isolated fixture uses the public `spatialScaleFactor: 2` configuration and phase 0.5, fresh immutable 420v Rec.709 inputs with continuous PTS, and separate scaled-current/midpoint destinations. Processor and configuration remain alive through completion and `endSession()`. It does not change the deployed renderer.

隔离夹具采用公开 2× 空间配置和中点相位，逐帧更新不可变输入、连续 PTS，保活处理器与配置，分别读回放大原帧和中间帧；部署版不使用这条路径。

| Executed command / 已执行命令 | Result / 结果 |
| --- | --- |
| `./Scripts/test-joint-interpolation-gpu.sh --compile-only` | SDK 26.2 compilation passed; no GPU claim. / 编译通过。 |
| `./Scripts/test-joint-interpolation-gpu.sh --gpu` | Failed at 640×360→1280×720 readback: both destination planes were zero, while input colors/positions were correct. Earlier repeated-input variant also lacked a valid GPU timestamp; no throughput numbers accepted. / 两张输出为空，不能计通过。 |
| `MONIVIEW_JOINT_CASES=640 ./Scripts/test-joint-interpolation-gpu.sh --gpu` after configuration retention / 配置保活后 | Failed at steady command 2 due to zero/unavailable GPU timestamps before readback; this final fixture run is not a pass. / 稳态 GPU 时间无效，未达到读回检查。 |
| `MTL_DEBUG_LAYER=1 MONIVIEW_JOINT_CASES=960 ./Scripts/test-joint-interpolation-gpu.sh --async-diagnostic` | Failed: `VTFrameProcessorErrorDomain -19730`, “Processor is not initialized”, despite successful session startup. Repeating with configuration strongly retained through completion did not fix it. / 保活配置后仍未初始化。 |
| `MTL_DEBUG_LAYER=1 MONIVIEW_JOINT_CASES=1920 ./Scripts/test-joint-interpolation-gpu.sh --async-diagnostic` | Same -19730 at 1920×1080→3840×2160; no generated output or GPU/presentation timing accepted. / 4K 输出实验同样失败。 |

The configuration object reports spatial factor 2 and supported 420v, but the above processing did not succeed on this Mac/OS/SDK. The root cause remains unresolved; these observations do not prove an Apple bug, a hardware limitation or universal lack of support. They also do not invalidate the separately passing temporal-only fixture. The joint path is **not enabled in production**. / 根因未解决，不据此认定 Apple 缺陷、硬件限制或所有设备都不支持；不影响另行通过的纯插帧测试。联合路径未启用。

## Real UVC interpolation acceptance, builds 14–15 — 2026-10-06 / 真实采集卡插帧验收

Machine/环境: M5 Max, macOS 27.0.1, Swift 6.2.4, SDK 26.2, Jemdo Video UVC 1080p60 (420v, no color metadata), built-in XDR display switched to ProMotion (app reports 120 Hz link).

**Passed on real input / 真实输入通过**

- After the display was switched 60 Hz to ProMotion through the native UI, the app reported a 120 Hz link and 120 Hz cap. / 切换 ProMotion 后正确识别 120 Hz。
- Smooth tier at 1080p60 input: interpolation ran continuously ("插帧运行中"), 45-58 generated FPS on the rolling counter, adaptive working size 960x540 to 854x480, midpoint cost 5.8-6.6 ms against the 8.33 ms slot, zero capture drops, live audio monitoring. / 流畅档真实运行，生成 45-58 FPS，预算内，无采集丢帧。
- The status capsule now shows the real presented output ("插帧 X FPS" = presented sources + presented midpoints), hidden together with the engine badge via the 显示增强状态 setting. / 左上角状态条显示真实呈现帧数，可随增强状态设置一起隐藏。

**Changes shipped in these builds / 本批改动**

- Quality tier now steps its working size down under overload (floor 960 long edge) instead of refusing forever; native 1080p interpolation measured 14.5-18.2 ms versus the 7.5 ms admission budget on this machine. / 清晰档超预算时自适应降档，下限 960 长边；1080p 实测超出预算。
- After sustained headroom (P95 midpoint at or below 55 percent of the slot for about 90 presented midpoints, at most one raise per 10 s), the working size climbs back one rung; a rung that fails right after a raise is blocked for the rest of the session. / 有余量时逐级回升，回升后失败的档位本轮不再尝试。
- A CAMetalLayer that stops vending drawables (observed once as a stuck black preview with "呈现中断，重建预览" after the 60 Hz to ProMotion switch in fullscreen) now retires and rebuilds like a presentation failure. / 图层不再产出 drawable 时按呈现失败重建预览。

**Failed or pending observations, honestly recorded / 如实记录的未通过项**

- The stuck-preview recovery fix has not been re-verified against a real display-mode change; the Mac locked before that scenario could be rerun. / 刷新率切换恢复修复尚未实测复核。
- With other video apps active (VTDecoderXPCService, Telegram playback), source-path GPU time rose to 15-23 ms and render rate dipped to 38 FPS; the policy stepped down and fell back as designed. Quiet-system readings were 1.8-3.1 ms GPU earlier; a same-conditions rerun is pending. / 系统繁忙时源帧 GPU 时间升高，策略按设计降级；待空闲环境复测。
- 30 to 60 interpolation on real input and 4K target plus interpolation have not been exercised on this hardware yet. / 30 帧输入插帧与 4K 目标加插帧未实测。
- Redeploying the ad-hoc-signed package invalidated the camera grant (8 stale TCC entries had accumulated for this bundle id). After a tccutil reset the system logged the new request as AUTHREQ_PROMPTING with "Delaying prompt"; the Mac locked before the prompt could be accepted, so builds 14-15 are not yet camera-authorized on this machine. / 重打包导致摄像头授权失效，弹窗延迟出现；锁屏前未能点击允许。

## Stable local signing and build 16 — 2026-10-06 / 稳定本地签名与 build 16

Ad-hoc signing changes the cdhash on every rebuild, so each redeploy dropped the camera/microphone grant. A self-signed code-signing identity (MoniView Local Dev, RSA 2048, 10-year) now lives in a dedicated keychain (`~/Library/Keychains/moniview-signing.keychain-db`, random password in user-local `~/.config/moniview/signing-keychain-password`, partition list preset for codesign). `build-app.sh` accepts `MONIVIEW_SIGN_IDENTITY` + `MONIVIEW_SIGN_KEYCHAIN`, unlocks the keychain non-interactively, and signs through it; defaults remain ad-hoc for everyone else. Signing was verified working while the screen was locked. / 临时签名每次重打包都会让授权失效。新建独立钥匙串保存自签名身份，构建脚本可用环境变量解锁并用它签名，默认值对其他开发者不变；锁屏下签名已验证可用。

Build **0.2.0 (16)** deployed to /Applications with this identity (backup: `~/Developer/MoniView-app-backups/20261006-build15`; that backup directory was cleaned up on 2026-10-11 / 该备份目录已于 2026-10-11 清理), `codesign --verify --strict` passed, all three regression scripts and plutil lint passed. The UI change in this build reports total presented output FPS (sources + midpoints) in the status capsule, right HUD and enhancement sheet, replacing the generated-only numbers. / build 16 已用稳定身份部署，校验与回归通过；界面三处的插帧帧率统一为真实呈现总帧数。

**Pending on unlock / 待解锁后处理**: accept the camera and microphone prompts once (they were re-issued for the stable identity after the tccutil reset); grants then survive future rebuilds. Commits `6966981` and `64b87f1` are local only — the GitHub credential expired mid-session (gh token invalid, no keychain entry, SSH key not authorized), so `git push` needs re-authentication first. / 解锁后允许一次摄像头与麦克风弹窗即可，之后重打包不再失效。两个新提交仍在本地：GitHub 凭据已过期，需先重新登录再推送。

## Interpolation clarity, output counts and frame-rate shortcuts — 2026-10-06 / 插帧清晰度、输出计数与帧率入口

Environment / 环境: Apple M5 Max (sysctl), macOS 27.0.1, Swift 6.2.4, macOS SDK 26.2, built-in display reported at 120 Hz.

- Clear retains its 1920px long-edge cap and no longer secretly steps down to 960×540. Smooth stops its adaptive ladder at 854px instead of 640px; it still trades moving detail for cost. / 清晰档不再暗降到 540p；流畅档不再降到长边 640，但较低分辨率中间帧仍可能偏软。
- Admission checks midpoint <= 1.5 slots, source <= 0.9 slot, pair P95 sum <= 90% of the source cycle, and presentation deadlines. The displayed cost/budget now describe the pair. This is a scheduling-policy change, not evidence of faster GPU inference. / 准入与预算改用整对周期并保留单项及呈现期限；这不等于 GPU 推理加速。
- All output FPS surfaces count presented source + generated frames in one window. Source redraws are deduplicated across windows; epoch checks are atomic with counting, excluding retired streams. Native fallback reports its actual source output instead of zero. / 按实际上屏回调统计原帧与生成帧总和，原帧重绘去重、旧流计数过滤；回退时不再显示输出 0。
- The shortcuts show only advertised 30/45/50/60 choices; remaining advertised rates stay in the picker. Jemdo discovery reports 1080p/720p fixed approximately 30, 50, 60 FPS (also 10/20), no 45 FPS. Synthetic 45→90 results do not certify Jemdo at 45 FPS. / 按设备能力显示快捷档位；Jemdo 没有 45 档，不能将合成输入测试当作真机支持。

### Executed validation / 已执行验证

| Scenario / 场景 | Result / 结果 |
| --- | --- |
| Debug build; signed release packaging; strings lint; interpolation policy (181 checks); capture compatibility including output sampling/retired epoch regression | PASS |
| GPU interpolation fixture under Metal validation, including orientation/color/fallback/resource lifetime | PASS; synthetic pixels, no image-quality certification |
| Synthetic 1920×1080 @30, Clear, native target, real window | PASS smoke; measured working size 1920×1080, steady output 60 FPS, pair P95 examples 20.5–22.6 ms against 30 ms budget |
| Synthetic 1280×720 @45, Smooth, 4K target, low-latency cap disabled, real window | PASS smoke; steady output 90 FPS, work 960×540, pair P95 examples 11.0–11.4 ms against 20 ms budget. No native 4K midpoint or uniform 90 Hz spacing claim |
| Synthetic 1920×1080 @60, Clear, budget fallback allowed | PASS fallback/order/disable smoke; working size remained 1920×1080; 5 midpoints across the test, most windows output 60 with generation 0. This does NOT pass 60→120 |
| Synthetic @60, Smooth, ordinary window/minimize/restore/disable smoke after visibility guard change | PASS smoke; 695 presented midpoints in total; no >=85% target windows. This does NOT pass sustained 120 |
| Strict @60→120 | FAILED. Earlier attempts produced windows near 120 but failed acceptance; another run retired its layer at startup after missing presentation callbacks. Strict acceptance remains unresolved |
| Injected missing presentation callbacks with cleared input | PASS; old layer retired without recycling outstanding tokens |

Visibility is now checked before presentation timeout retirement, so an occluded/minimized window is not immediately treated as an active presentation failure. The regular smoke and injected-loss tests pass; this does not prove recovery from every screen-mode change. / 已先判断窗口可见性，再判断呈现超时；普通恢复与故障注入通过，不代表所有刷新率切换都已验证。

### Installed app / 部署与真实输入

Build 17 was installed with the same local signing identity and strict verification passed. Real Jemdo 1920×1080 420v @60 resumed without a new permission grant. Clear showed native output approximately 58–61 FPS, generation 0, working size 1920×1080, a pair cost example 27.9 ms against 15 ms, and live audio level/monitoring. Build 18 then added the conditional 50 FPS shortcut and was installed after backing up build 17; strict verification passed. / build 17 真实采集与音频恢复，清晰档超预算后仍正常显示原帧；build 18 已安装快捷帧率改动并通过签名验证。

Correction to the previous signing note: the keychain search-list command had concatenated the original keychain paths, which hid GitHub credentials. Restoring the separate original paths restored gh authentication; no credential refresh or new token was required. Persistent signing is intended to improve permission continuity, not a promise that macOS will never ask again. / 更正上一段：GitHub 失败由钥匙串搜索列表写错导致，恢复路径后登录恢复；稳定签名不能承诺永不重新授权。

Pending: real Jemdo 30/50 FPS interpolation, visual motion-artifact comparison, strict stable 120, screen refresh changes, native 4K UVC and other cards/computers, joint AI upscaling + interpolation, iPad. Neither these smoke tests nor callback FPS measure HDMI end-to-end latency. / 未完成项如上；帧率回调和窗口测试不测 HDMI 总延迟。

### 2026-10-06 — multiplier/quality split and force override (builds 19/20)

- Same M5 Max / macOS 27.0.1 / SDK 26.2 / 120 Hz display as above. Debug build, release bundle 19/20, local signing and string lint completed. Non-AI Swift build completed. Policy checks increased to 229; legacy/current settings, override defaults, shared presentation counters, interval dedup/reset and skip counters passed pure compatibility tests. These do not prove GPU throughput.
- The force switch bypasses measured budget and budget-driven resolution reduction, not display/runtime/input eligibility, presentation deadlines or GPU error handling. Medium uses a fixed 1280 long-edge cap; High uses 1920. All three status surfaces still report actual presented output and generated counts. 90/120 capture shortcuts are conditional on advertised support; Jemdo advertised no such rates and correctly did not show them.
- Synthetic 1080p50 / Medium / Force / native output: display-window smoke passed, 710 generated presentations total, 12 sample windows with generated count >=85% of the requested target. This was run with the production app present, so it is not an isolated comparative benchmark or proof of evenly paced 100 FPS.
- Synthetic 1080p60 / Low / Force: smoke returned PASS with 339 generated presentations but zero >=85% target windows; later zero-output windows invalidate a sustained-throughput interpretation. Strict 120 FPS acceptance has NOT passed.
- Real Jemdo 1080p50 / High / Force / MetalFX screen output recorded capture50, source-GPU43, generated36, actual output78 in a diagnostic sample. Real 1080p60 while changing quality recorded actual output71–101 across samples; these interactive samples are not a controlled average or speedup comparison.
- A later real 60 / Medium / Force / MetalFX screen-output observation in build20 recorded capture60, source-GPU49–52, generated39–43, actual output89–94, cost15.6–18.3ms against15ms nominal pair budget. It confirms override generation even over budget, not stable120 or a smoothness guarantee.
- The instrumented 50 FPS zero-render/zero-output condition reported `previewState=hidden`, while capture continued50. A screenshot of a bound window alone does not prove the window is visible to the compositor. It must not be counted as GPU-load failure. Earlier uninstrumented 60 zero-output observations remain inconclusive. No semaphore recycling or speculative GPU reset was introduced. Hidden state now reports presentation paused and resets presentation interval baseline.
- Still unverified: sustained120 under controlled visible-window conditions, game motion quality/ghosting, true HDMI-to-screen latency, arbitrary 45/50→60 conversion, native4K UVC, old60Hz Mac runtime, iPad, and alternative RIFE/Core ML performance.

### 2026-10-06 — exact duplicates, compact controls and strict pacing failure

- Same M5 Max / macOS 27.0.1 / SDK 26.2 environment. Detector test passed 41 checks for 420v/420f/BGRA, active rows versus padding, UV changes, image-interpretation metadata and conservative unsupported cases. Hot-cache CPU benchmark (100 calls after 3 warmups) averaged 132.0 µs for identical 1080p and 322.1 µs for identical 4K 420v in one local run; these are averages, not P95, real capture measurements or HDMI latency.
- `MONIVIEW_TEST_DUPLICATES=1 MONIVIEW_TEST_FPS=30 MONIVIEW_TEST_FORCE=1` display fixture passed the exact-skip assertion and order/disable/minimize smoke, with 232 generated presentations across the run. It deliberately repeats synthetic pixels with distinct PTS. It does not certify content-cadence retiming or identify game FPS.
- The visible-window strict test `MONIVIEW_REQUIRE_120=1 MONIVIEW_TEST_FPS=60 MONIVIEW_TEST_FORCE=1 MONIVIEW_TEST_KEEP_EFFICIENT=1 ./Scripts/test-preview-interpolation-display.sh` **FAILED** its assertion (exit 133): only 2/30 acceptance windows met the strict thresholds, mean presented interval 9.648 ms, P95 16.667 ms. Working size was 960×540; late pair-cost examples 4.87–6.82 ms fit the 15 ms budget, yet output samples were 82/92 FPS. This is evidence of missed presentation slots beyond inference budget. Force is not a guarantee of 120. Disabled fallback returned to native 60. No performance improvement is claimed from changing controls or statistics.
- Ordinary AI-capable release bundle build 23 and debug build completed with Apple SDK. Non-AI release packaging build 21 also completed earlier; that fallback bundle was not installed. Normal production still retains standalone AI upscaling but uses spatial scaling while interpolation is active.
- Compact enhancement controls move explanations to tooltips and force/duplicate controls into More options, retain real output/generated counts and processing budget, and cap panel height with scrolling. ScreenCaptureKit input and source-game telemetry are not implemented.

Still pending: stable real UVC 60→120, strict stable pacing, game ghosting/blur comparisons, native 4K capture, 60 Hz older Macs, iPad, and HDMI end-to-end latency. The synthetic strict failure must not be relabelled as a pass.

### Final control verification and rejected scheduling experiment

- Signed builds 23–25 were opened locally while refining the panel. In build25 the native UI verified content-sized height, collapsed More options, aligned dropdowns, real output/generated counts and budget fallback. Jemdo delivered 1920×1080 at approximately60; High with Force off showed native output60/61, generation0, measured pair cost18.9–21.2ms versus15ms in interactive UI samples. These are not a controlled performance comparison. The source image was black during these UI checks; no claim is made about motion quality or black-image root cause. No new camera/microphone prompt appeared.
- A trial aligning all requested times to the refresh grid and feeding presented times back into scheduling failed the same strict thresholds: 1/30 windows, mean10.136ms, P9516.667ms (exit133); many callbacks were one refresh late. The production app was stopped for this trial. Conditions differed from the earlier test, so this is not proof of a speed regression; it is no evidence of improvement. The trial was locally reverted and is not deployed.
- Final policy checks increased to234 after regression coverage for retaining an active GPU-error cooldown across a Force-only change. Changing Force still clears budget-only cooldown; it does not bypass the GPU error guard. Audio FIFO and configuration-revision scripts also reran successfully.
- Final normal bundle: build27, signed using the same local identity. Stable120 remains unresolved; detailed actual-presentation deadline tracing and bounded scheduling changes need separate acceptance before shipping.

### 2026-10-06 — completion budgets, input ownership and a bounded 120 FPS pass (build29)

Environment: Apple M5 Max, macOS27.0.1, Swift6.2.4, macOS SDK26.2, arm64. The production app was stopped for the strict synthetic-window runs below. No claim is made that all unrelated system GPU work was absent. / 环境如上；严格合成窗口运行时退出了产品预览，不声称整机没有其他后台工作。

**Implemented / 已修改**

- Matching native-size IOSurface source buffers can be retained directly when every known processor attribute, Rec.709, orientation and explicit Center top-field chroma requirement is satisfied. Unknown/conflicting chroma or SDK requirements retain conversion. The inputs are not mutated and all processing resources survive in-flight stop. / 满足全部条件的同尺寸输入省去两次源帧拷贝，未知或冲突信息保守回退，输入不修改且停止时仍保活。
- Pair budgets now use the larger of CPU+GPU timestamps or encode-start→completion-callback elapsed for each command. This corrects undercounted processor/queue waits; it is not acceleration, GPU utilization or HDMI latency. Force still bypasses budget, not deadlines. A deadline fallback no longer leaves the prior running label unchanged. / 修正遗漏等待的计时及过期运行状态，不宣称统计修改等于提速。
- Spatial-scaler failed-key pruning is periodic; per-key retry deadlines and two-entry resource ownership remain intact. / 减少每帧失败键清理，重试与保活规则不变。

**Executed / 已执行**

| Command or scenario / 命令或场景 | Actual result / 实际结果 |
| --- | --- |
| `swift --version`; `xcrun --sdk macosx --show-sdk-version`; `swift build`; release packaging via `Scripts/build-app.sh` | PASS, versions above; normal signed build29 produced |
| Non-AI Swift build and `MONIVIEW_DISABLE_AI=1 ... Scripts/build-app.sh` | PASS, signed non-AI bundle29 produced and launched; no unsupported ML dependency required |
| Audio FIFO, configuration revision, capture compatibility, exact-duplicate detector and interpolation policy scripts | PASS; policy248 checks and duplicate41 checks. These are not real UVC/audio stress acceptance |
| `plutil -lint` on both localized strings | PASS |
| `Scripts/test-frame-interpolator-gpu.sh` under Metal validation | PASS16 synthetic cases, including missing top chroma, missing both locations, conflicting bottom location, range/color/orientation/non-IOSurface fallback and native-input in-flight stop |
| `Scripts/test-metal-upscaler-lru.sh --gpu` under Metal validation | PASS:20 alternating calls, two cached resources, evicted resource retained through readback |
| Optimized `Scripts/test-interpolation-spatial-gpu.sh --gpu` | PASS10 compatible synthetic cases. Sources720p/1080p/4K; midpoint then spatial2K/4K output. Direct960→3840 exceeds the existing3× scaler guard and is explicitly excluded, not relabeled as PASS |
| Strict1080p60 / Low / Force / MetalFX2K, native960×540-point window, low-latency target cap off, sharpening strength0 | **PASS30/30** acceptance windows: actual source59.97 + generated60.00 = output119.97 FPS, mean presented interval8.336ms, P958.333ms |
| Repeat same strict configuration after explicit-chroma guard and synthetic metadata correction | **PASS30/30**: source59.97 + generated59.90 = output119.87 FPS, mean8.343ms, P958.333ms over30.000s. CAD callbacks120/sec are diagnostic only; acceptance uses actual positive drawable presented times |
| Synthetic1080p30 / High / Force / MetalFX4K, target cap off, strength0.35 | PASS ordering/bound/disable/minimize-restore smoke,464 generated presentations,15 windows at >=85% generation target; steady samples output60. Not a strict120, real4K capture or game-quality result |
| Synthetic1080p60 / High / Force off, native target, budget fallback allowed | PASS fallback/order/disable/minimize-restore smoke;616 generated presentations across the run but no >=85% target windows. Does not pass120 |
| Strict1080p60 / High / Force / native target | **FAILED0/30**, source47.43 + generated28.20 = output75.63 FPS; mean13.224ms, P9525.000ms. The high-tier result must not inherit the low-tier PASS |
| StrictHigh / Force / forced old source-copy path | **FAILED0/30**, native output60.00 FPS, generation0; the deadline prevented generation despite Force. Test-only comparison does not alter the product |
| Low + screen target run interrupted by lock/occlusion | SKIP exit2; not a performance failure or PASS |

Offscreen original/copy comparison used fresh adjacent420v synthetic buffers,2 warmups and20 measured commands per case. At1080p→2K the original path's mean CPU encode was0.140ms versus copy0.231ms, but completion wall means were10.973/11.339ms; at4K they were11.118/10.487ms respectively. This small sequential sample does **not** demonstrate a consistent total-path speedup. Original GPU timestamp spans near1ms omitted waits visible in completion wall time. The optimization removes copies; it is not advertised as a percentage throughput gain. / 离屏小样本只证明少做拷贝及 GPU 时间戳不能代表完整经过时间，不声称整条链路稳定提速。

**Deployment and real input boundary / 部署及真实输入边界**

Normal build0.2.0(29) was signed with the existing local identity, backed up the previous installed build27 and deployed to Applications. Strict codesign verification passed. Packaged and installed executable SHA256 both equal `967d1544a0093be9bebb649d57d94f1f3a665bba2b4b0a778f778ca0459eaf17`. The non-AI package was launched before restoring the normal package. Neither main nor a release was published, and workflow files were not changed. / 新版安装及签名、哈希一致性通过；旧版已备份，不合并main、不发release、不改手动构建策略。

After launch, local diagnostics confirmed Jemdo1920×1080,420v, capture60 and the audio-monitoring path, with missing top/bottom chroma attachments. This actual device therefore uses conservative conversion rather than receiving invented Center metadata. The Mac relocked before visible packaged-app acceptance: presented output0 while locked is **not** a120 test or a black-image diagnosis. No audible audio, live game motion, packaged visual quality or true device120 claim is made from these diagnostics. / 真机可确认采集格式、60帧及监听路径；缺失色度附件不伪造。重新锁屏后的输出0不能用来判断黑屏原因，也不能替代可见窗口、可听音频或真实游戏验收。

Pending: real Jemdo visible-window30/50/60 quality and pacing,120 with actual device metadata/conversion, full-screen game motion/blur, native4K UVC, other cards/Macs, older60Hz computers, joint neural spatial+temporal processing, long-term A/V recording/fault coverage, Thread Sanitizer and HDMI end-to-end latency. The existing standalone AI option remains present and paused during interpolation. No speculative scheduler/backend prototype was shipped. / 未覆盖项如上；独立 AI 超分保留但插帧期间暂停，未部署未验收的调度实验。

## Cadence unification and Flow Beta tier — 2026-10-07 / 节奏统一与光流 Beta 档

Same Mac, same SDK as above. Deployed build 0.2.0(45), signed with the local identity; previous installed builds backed up. / 同机同 SDK；部署 0.2.0(45)，本地签名，旧版已备份。

**Automated results / 自动化结果**

| Check / 检查 | Result / 结果 |
| --- | --- |
| `swift build` | PASS |
| `Scripts/test-frame-interpolation-policy.sh` | PASS 292 checks |
| `Scripts/test-content-cadence-policy.sh` | PASS 18 checks (stability, fractional rates, unique PTS cadence, presentation qualification) |
| `Scripts/test-video-frame-duplicates.sh` | PASS 41 checks |
| `Scripts/test-capture-compatibility.sh` | PASS |
| `Scripts/test-configuration-revision.sh` | PASS |
| `Scripts/test-audio-buffer.sh` / `test-recorder-faults.sh` | PASS |
| `MONIVIEW_TEST_FLOWBLEND=1 MONIVIEW_TEST_FPS=60 Scripts/test-preview-interpolation-display.sh` (120 Hz internal display, synthetic 1920x1080) | PASS: 60 source + 60 generated actually presented per second sustained across 15+ windows, pair P95 about 5 ms vs 15 ms pair budget, working size 1280x720, ordering/drawable-bound/disable/minimize-restore smoke all PASS |
| `Scripts/test-flow-blend.sh` | Image checks PASS (BGRA and 420v moving block). The 4 ms p95 gate is an idle-GPU gate: it passes with an idle GPU (about 0.7 ms median) and misses (about 5-8 ms p95) while the preview app itself loads the GPU; the runtime admission machinery handles the loaded case by backing off. |

**Real-device state / 真机状态**

The packaged app was driven to select the 光流 Beta tier with the real Jemdo 1080p60 420v input. Engine selection, tier persistence and the dedup path verified live: with static Switch output all 60 adjacent pairs per second deduplicate, no new presentation is produced, and the status reads "重复画面 · 跳过插帧" instead of the previous stale labels. Two stale-state bugs found by real observation and fixed: a permanently stuck "gpu-busy" preview state when all frames deduplicate, and the interpolation status never refreshing during full dedup (it could show a launch-time "refresh insufficient" forever). The "插帧运行中" label now reflects steadily presented midpoint+endpoint pairs; the stricter deadline check remains only the adaptive step-up gate after observing that sub-vsync phase made it permanently false at 8.3 ms slots despite perfect presented cadence. / 真机 420v 输入下光流档选择、持久化与去重路径已核实；静态画面下全帧去重、无新呈现、状态正确。修复两个真实观察到的过期状态问题。

**Not verified here / 未验证**

Real game motion quality of the Flow Beta tier (motion edges, dissolve fallbacks) still needs a gameplay session; the synthetic fixture validates throughput and presentation, not perceived quality. RIFE Core ML/MLX route remains shelved on measured cost (about 168 ms at 854x480 per pair on this M5 Max), not licensing (MIT). Flow Beta currently shares the macOS 26+ interpolation-section gate even though the engine is plain Metal. / 光流档真实游戏画质待游戏会话验收；RIFE 因实测成本搁置（MIT 许可无阻碍）；光流档暂随 macOS 26+ 插帧区门槛。


## Earlier 2026-10-07 snapshot / 2026-10-07 早期快照：输入节奏与三相位

These results precede the final 0.55 sharpening/Vivid/Follow matrix below; they do not certify the newer configuration. / 以下结果早于后述最终增强强度、鲜艳色彩及跟随组合，不能代替新配置验收。

- InputContentCadence isolated CPU fixture: 1143 checks, including 20/30/40/60 updates, source epochs, PTS discontinuities, stale observations and reset/publication races. CaptureManager consumes this input-side observer; rendering no longer supplies the estimate.
- Strict Flow Beta 1080p60→120, screen target 3024×1701, force ON, continuously visible near-fullscreen floating fixture: 30/30 eligible windows; source 59.73 FPS, generated 59.50, actual sum 119.23; mean interval 8.387 ms, P95 8.333 ms. Two fullscreen-Space attempts were inconclusive/failed presentation recovery and are not acceptance evidence.
- Flow 60-sampled / repeated-three-times source (20 unique FPS), screen target, exact dedup, force ON: steady 7/7 and restart 6/6 windows; source ~20, generated ~40. Full three-presentation pair structure passed before and after restart. Not a claim of constant 60 for arbitrary 20–30 variation.
- Flow image fixture: 235/235 checks passed. Separate performance sweeps are not general throughput or game-artifact certification.
- Production window-source audio lifecycle and short recording: selected external audio delivered while preview muted, source switch and audio off/on recovered; actual video/audio time-range overlap 2.401 s and track start offset 1.437 ms. This does not establish audible monitoring or long-duration AV sync.
- Real ScreenCaptureKit fixture after Retina/display/generation fixes: 16 checks; animated window 1600×1064 BGRA, increasing PTS, 280 frames in the observation; stop/restart and static identical content passed. Multi-display migration and real game input focus remain unaccepted.
- Build 92 installed with a stable local development certificate. Native Chinese capture UI verified: shortcuts and content reading share one row; full-rate, resolution and other dropdowns share their left edge. Build 92 is a local development bundle, not an App Store submission. Later UI size/shortcut changes require their own native confirmation.
- Required remaining acceptance: current real game moving scenes, all UI preset combinations after final build, arbitrary-cadence fixed-output resampling, optional original-window overlay/input behavior, sandbox/file permission runtime and App Store distribution signing.

## Current build 100 preset and readout acceptance / 构建 100 预设与读数验收

This section supersedes the build 96 preset behaviour below; the 60→120 results stay unchanged. / 本节替代下方构建 96 的预设结论；60→120 结果不变。

| Check / 检查 | Result / 结果 |
| --- | --- |
| Preset completeness / 预设完整性 | PASS: CPU table over capability sets {flow, quality}, {flow} and {} crossed with every previous engine state. Smoothness and Quality set enhancement on, their engine, force on and content-follow on; Native enhancement turns interpolation off; a missing engine falls back to off without claiming availability. The panel caption follows the resolved engine, so a fallback or a disabled engine is no longer described as the preset's own combination. / 能力集与历史引擎交叉表驱动通过；面板说明按实际解析出的引擎显示，回退或关闭不再写成预设原组合。 |
| Failure-path accounting / 失败路径 | PASS: a failed GPU command clears the queue, schedule, midpoint and published pair even when a colour edit changed the settings between encode and completion, and a late failure callback from an older stream or presentation epoch can no longer clear the state a newer generation published. / GPU 命令失败时即使中途改过色彩也会清理队列、排程、中点与已发布配对；旧代际迟到的失败回调不再清空新代际状态。 |
| Interpolated-pair readout / 插帧读数 | PASS: synthetic 30→60 with Follow, Flow engine and Match Display; a 20 Hz probe over 6 s of steady output read the published pair 120/120 times with zero missing samples and zero mismatches in the checked 2x regime, and disabling interpolation cleared it immediately. A 60→20 three-phase run passed the same presence check; its step is covered by the phase-structure assertions because the low-rate estimate keeps moving while that queue fills. Fake-clock checks cover the 1.25 s window, renewal re-arming it, expiry after renewal, an older epoch failing to republish, fallback non-renewal, future timestamps and hard resets. / 2×稳定窗口120/120次有效且无缺失；3×只断言读数存在，其步长由相位结构用例覆盖；假时钟覆盖窗口、续期、过期、旧代际不可覆盖与硬重置。 |
| 30→60 Flow switch/restart / 光流切换与重启 | PASS: switch 7/7 windows, restart 6/6 windows, source ≈30.0 + generated ≈30.0 FPS. Pair interval P95 measured 16.667–25.0 ms across runs at the Match Display target depending on GPU load, so uniform 60 Hz spacing is not certified. / 切换 7/7、重启 6/6；配对 P95 随 GPU 负载在 16.667–25.0 ms 之间波动，不代表均匀60帧间距。 |
| GPU suites / GPU 套件 | PASS in explicit GPU mode: flow-blend image checks (289/289), the frame interpolator fixture, and the spatial interpolation fixture (10 chained VT→MetalFX cases). The joint temporal/spatial script defaults to compile-only and its explicit `--gpu` path fails on this Mac; it is not on the production path and is not counted as a passing suite. / 光流图像（289/289）、插帧与空间套件按 GPU 模式实测通过；联合脚本默认只编译，显式 `--gpu` 在本机失败且不在生产路径，不计为通过。 |
| CPU suites / CPU 套件 | PASS: capture compatibility, frame-rate policy, configuration revision, content cadence, interpolation policy, input cadence, recorder faults, duplicate comparison, window audio, window policy, audio buffer, upscaler LRU. The real ScreenCaptureKit window fixture passed 16 checks; one earlier run hit a transient stop-time crash and passed on re-run, so a single green run is required per change. / 上述套件通过；窗口夹具 16 项通过，曾出现一次停止时的耦发崩溃，重跑通过。 |
| Localization / 本地化 | PASS: 263 keys per language, 123 source references, 526 bundle lookups and 4 permission messages. / 字符串与引用检查通过。 |
| Install and native smoke / 安装与实机烟雾 | Build 0.2.0 (100) signed, verified and installed over build 99; packaged and installed hashes both d1f2fea0baec3e4d424cef6ef45803a0fa6e252e19a237631c83a509856f008a. Selecting Quality enabled smooth interpolation, force and Follow with the high 1080p tier and a caption naming that engine; Smoothness switched to native-size Flow at 0.55; Native enhancement turned interpolation off at 1.00/Match Display. Real game motion on the capture card is still required before claiming the flicker fix for live gameplay. / 构建100签名安装、哈希一致；实机鼠标切换三个预设的开关组合与说明均正确，真实游戏运动画面仍需实机确认。 |

## Current build 96 matrix / 当前构建 96 验证

This section supersedes earlier performance claims for the configurations listed. All presentation fixtures use synthetic input on this Mac's 120 Hz display; they do not certify real game artifacts, controller/HDMI latency or other hardware. / 本节以所列配置的新结果替代历史性能结论。呈现测试使用本机120 Hz屏幕及合成源，不认证游戏伪影、操作／HDMI延迟或其他硬件。

| Check / 检查 | Result / 结果 |
| --- | --- |
| Localization / 本地化 | PASS: 254 keys in each language, 36 format signatures, 125 UI references including dynamic preset names/tooltips, 8 language preference orders, 508 Foundation bundle lookups and 4 permission descriptions. / 资源、格式、动态预设、提示、读取与回退通过。 |
| Input cadence / 输入节奏 | PASS: 1566 CPU checks; independent bounded worker, original PTS, stale/static/epoch resets. / 独立观察、原始时间戳、过期／静止及代次重置通过。 |
| Frame policy / 插帧策略 | PASS: 372 CPU checks; no GPU acceptance implied. / 策略通过，不替代GPU验收。 |
| Duplicate comparison / 重复帧比较 | PASS: 152 CPU checks, including tolerance early exit versus full-count reference at fractional boundaries, both 420 formats and BGRA. Strict equality is unchanged. / 容差超限早退与完整计数对照通过，严格去重不变。 |
| Capture settings / 采集设置 | PASS: capability-aware preset restore, native enhancement 1.00/screen/interpolation off, preferred engine persistence, stream-epoch publisher rejection, independent audio/window recording gates. / 能力回退、预设与代次发布等兼容检查通过。 |
| Flow image / 光流图像 | PASS: 289/289 GPU checks, including quarter/three-quarter correspondence. / 含非中点相位，图像检查通过。 |
| 30→60 Flow engine switch / 光流引擎切换 | PASS: 0.55/screen/force/Follow; switch to high quality then restore Flow; steady 7/7 and restart 6/6, source and generated ~30 FPS each, pair interval P95 16.667ms. / 切换恢复与完整帧对通过。 |
| 20→60 phases / 三相位 | PASS: 0.55/screen/force/Follow, steady 7/7 and restart 6/6; source 21.43 + generated 39.29 ≈60.72 FPS, full pair ordering verified. P95 25ms means this does not certify uniformly spaced constant60. / 三相位及恢复通过，帧距不计均匀恒60验收。 |
| Follow off/on / 跟随关闭恢复 | PASS: capture remains 60; OFF reports actual 60×2 and generated 57–58 FPS, restore ON reports actual content 30×2; original engine/force/target choices preserved. First restored window generated 23 FPS, so this is transition acceptance, not instantaneous steady throughput. / 采集档位不变、配对恢复通过；恢复首秒不计稳定吞吐。 |
| 60→120 screen pressure / 匹配屏幕压力 | FAIL: 0.55/Vivid/screen/Follow OFF, 26/30 strict windows (required ≥27), output 117.13 FPS. / 严格窗口数未达门槛。 |
| 60→120 unique input + Follow / 真实60内容跟随 | FAIL: final 0.55/Vivid/native/Follow ON, 7/30 strict windows, source 47.47 + generated 46.97 = 94.43 FPS, mean interval 10.590ms, P95 16.667ms. / 最终组合未达稳定120，不能按通过交付。 |

The adjacent-input pairing correction needs fresh same-epoch input cadence evidence. Unknown evidence still uses unique-content pairing; mailbox sequence gaps and extra comparison/GPU work remain suspected contributors to the Follow throughput loss, not proven sole causes. The bounded final retry stopped without relaxing the gate. / 相邻配对修正需新鲜同代次输入证据；未知时保留内容配对。观察丢样及比较／GPU负担仍是嫌疑，未证实单一根因；最后重测后停止，不降低门槛。

No shared multi-phase batch API ships: the experimental implementation was withdrawn before production integration. Overlay, actual sandbox runtime, store distribution and iPad remain staged work in [NEXT_BETA.md](NEXT_BETA.md). Variable20–30→constant60 is not implemented by integer3×. / 同帧对批次原型未接生产，已撤回；窗口覆盖、沙盒、商店与iPad见阶段计划，整数3×不代表任意波动恒60。

Build0.2.0(96) was installed with the existing local development certificate after protecting build92. Signature verification passed; packaged and installed executable SHA256 both equal `8b3a70b8cc820c257c604a19928586f9e952c984229688d01375755e12e3f7fa`. This is unsandboxed local development deployment, not store distribution. / 旧版已保护，构建96安装、签名与哈希一致；本地开发包未启用沙盒，不是商店分发。

Native macOS per-app language was temporarily changed to English and restarted, then its override was removed and restarted back to system Simplified Chinese. Final native screenshots/AX confirmed translated single-line preset buttons and Auto, aligned capture dropdowns, visible compact audio, English color labels and localized Refresh help. Native1.00 selected screen processing3024×1701 with interpolation off; switching back preserved off and explicitly enabling restored force. Actual UVC preview resumed after restart, including a single119-FPS reading with Follow off; this snapshot is not sustained120 or game-motion acceptance. / 实际应用语言切换及系统中文恢复通过，临时覆盖已移除；英文漏译、按钮换行及刷新提示已修正。原生预设实测匹配屏幕且插帧关闭，切回保留关闭、重新开启恢复强制；真实采集预览恢复，单次119读数不计持续120验收。

## 2026-10-08 — Store preparation without signing / 非签名商店准备

- Source changes: camera authorization moves to actual video selection, discovery stays available before permission, and pending authorization resumes only the current device intent. No eligible USB video input means no automatic camera selection/request; internal and wireless cameras remain manual. Diagnostics resolve through Foundation's user Library. English/Chinese help, support and permission strings are bundled. / 权限移到实际视频选择，授权前可枚举，回调只恢复当前选择；没有符合条件的 USB 视频输入时不自动选摄像头／请求权限，内置与无线摄像头仍手动选择；诊断与双语资源准备完成。
- Executed `MONIVIEW_PREPARE_ONLY=1 MONIVIEW_BUILD=117 ./Scripts/build-app.sh`: Release compilation/linking succeeded with Apple Swift 6.2.4; arm64 preparation bundle 0.2.0 (117). Plist/privacy manifest and both locales' localization/permission resources passed `plutil -lint`. Shell syntax and `git diff --check` passed. / 完成 Release 编译、链接、资源解析、脚本语法及差异空白检查。
- Inspected prepared resources: every `MoniViewApp` help/menu localization lookup resolves in both bundled languages. Store metadata name/subtitle/promotion/description are within 30/30/170/4000 characters; keywords use 61 English and 83 Chinese UTF-8 bytes, within 100. / 核对双语帮助与菜单资源、文案字段限制。
- Prepared executable SHA-256: `f950dd2e4d45536e582389b8a92df21a9f6c5bf181ed4efca804e5f3ab73abfd`. Installed and ordinary packaged build116 retain `06b5dbc9793c50bb167cd93b9db372995e67032e82c9d571445a621227b634ac`. / 独立准备包与已安装116哈希分别记录，116未替换。
- No codesign/keychain operation, installation, account change, upload, new test-suite run or subagent review was performed. Compilation/resource checks do **not** certify the new permission flow at runtime, sandbox file/device access, interpolation performance or Store acceptance. Signed permission/hardware acceptance, final screenshots and genuine owner contact details remain pending. / 未签名、未操作钥匙串、未安装／改账号／上传、未跑新测试套件或子代理审查；编译资源检查不代表权限运行、沙盒、性能或上架验收。签名包实测、最终截图与真实联系资料尚待完成。

See [Store preparation](APP_STORE.md), [metadata draft](STORE_METADATA.json) and [review guide](STORE_REVIEW.md). / 详见对应准备与草稿文件。
