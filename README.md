<div align="center">

# MoniView

**A native, lightweight UVC / HDMI capture card monitor for macOS.**

Live preview, audio monitoring, recording, color tools, and MetalFX spatial scaling, built on SwiftUI, AVFoundation, Metal, Core Image, and VideoToolbox with no third-party runtime dependencies.

**English · [简体中文](README.zh-CN.md)**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-111827?logo=apple)
![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=white)
[![License: All Rights Reserved](https://img.shields.io/badge/license-All%20Rights%20Reserved-orange.svg)](LICENSE)

</div>

> **Status: early preview (0.2.0).** MoniView is a local developer build with ad-hoc or explicitly selected development signing. It is not notarized and is not on the Mac App Store. It targets macOS 14 or later. The interface follows the system language: English or Simplified Chinese.

MoniView turns a USB (UVC) capture card into a low-latency monitor window for an HDMI source: a camera, a console, or any other HDMI output.

### Interface language

English and Simplified Chinese are bundled locally. macOS selects the interface from the app language preference, or the system language order when no app preference is set. Quit and reopen MoniView after changing that preference. This includes settings, diagnostics and camera/microphone permission descriptions; device and source-window names retain their original names. `Scripts/test-localization.sh` checks resource parity, format arguments, UI keys, Foundation lookups and language fallback. Visual layout checks remain separate.

## What it does

- Enumerates the formats the device actually reports, including discrete steps and fractional rates such as 29.97 and 59.94 FPS.
- Keeps the preview low-latency: only the newest frame is retained, and capture, GPU rendering, audio, and video encoding run on separate queues with at most one preview GPU frame in flight.
- Monitors the capture card's audio input in real time with a level meter.
- Records H.264 video with AAC audio to a `.mov` file.
- Adjusts color and sharpening: brightness, contrast, saturation, vibrance, and highlight recovery.
- Scales the preview on the GPU with MetalFX, with a Lanczos compatibility fallback. On macOS 26+, Apple's low-latency ML super-resolution scaler is available as an optional method.
- Writes a diagnostics snapshot on the local machine only.

## Screenshots

![Enhance panel waiting for input in build 134](docs/images/moniview-enhance-en.png)

<details>
<summary>Earlier live preview and settings with a capture card</summary>

![MoniView live preview window](docs/images/moniview-window.png)

![MoniView capture settings](docs/images/moniview-controls.png)

These screenshots show the actual app connected to a Jemdo Video capture card. On-screen values depend on the connected device and are not performance benchmarks.

</details>

## Build and run

```sh
swift build -c release
./Scripts/build-app.sh
open build/MoniView.app
```

Only the Swift toolchain is needed; the Xcode Command Line Tools are enough and no Xcode project or full IDE is required. `Scripts/build-app.sh` wraps the SwiftPM release binary into `build/MoniView.app` with `Resources/MoniView.icns`, the bundled `PrivacyInfo.xcprivacy`, and a local signature (ad-hoc by default).

The optional AI path requires an Apple Swift 6.2+ / macOS SDK 26+ build and supported macOS 26+ hardware at runtime. Older Apple compilers build the spatial fallback; the deployment target remains macOS 14. A custom new compiler paired with an old SDK can explicitly package the fallback with `MONIVIEW_DISABLE_AI=1 ./Scripts/build-app.sh`. See [AI engineering notes](docs/AI_UPSCALING.md).

The script takes optional overrides: `MONIVIEW_VERSION`, `MONIVIEW_BUILD`, `MONIVIEW_ARCH`, `MONIVIEW_SIGN_IDENTITY`, `MONIVIEW_DISABLE_AI=1`, and `MONIVIEW_ENTITLEMENTS=1` to sign with `Resources/MoniView.entitlements` and the hardened runtime for sandbox verification. It verifies the signature, checks the bundled resources, and prints the architecture and version. For compilation/resource preparation without signing, use `MONIVIEW_PREPARE_ONLY=1 ./Scripts/build-app.sh`; this stages a separate `build/store-preparation/MoniView.app` without signing, installing or enabling App Sandbox. See [Store preparation](docs/APP_STORE.md) and [draft bilingual metadata](docs/STORE_METADATA.json).

Camera access is requested when a video input is selected; with no eligible USB capture card, startup does not request camera permission. Microphone permission is needed only to monitor or record audio, including the capture card's audio input; video-only monitoring does not require it. MoniView auto-selects an external USB video device and a matching audio input. Without one, video stays disconnected instead of automatically opening a built-in or wireless camera, including after unplugging the capture device. Cameras remain available for explicit selection in settings.

Help → Getting Started provides offline setup and permission-recovery instructions; Help also links to privacy and support.

With no signal, choose a Mac window or refresh USB sources directly from the preview. Stop recording before changing sources. Leaving window mode clears the window selection. Returning to device mode checks for external USB video inputs again. Built-in and wireless cameras still require manual selection.

The toolbar labels each action. Open Enhance, Color or Settings and keep Info open to compare measurements as you adjust the picture. The heading and close button stay visible when scrolling. Switching off enhancement pauses interpolation and remembers its settings. Low latency remains independently adjustable.

Enhance, Color and Settings panels gently rise and fade in above the toolbar. Switching keeps the card's bottom edge fixed while its height adjusts, with sequential content fades. The system's Reduce Motion preference removes scaling, movement and animated height changes.

**Window > Always on Top** keeps the preview above normal windows and remembers the choice across launches. Native full screen temporarily uses the normal window level; leaving full screen restores the saved preference. It does not change Spaces behavior or raise save panels and other app windows.

Enable **Show device status** for the source, buffer size and measured capture rate. Then enable **Show enhancement status** to include processing details and, during interpolation, output and generated FPS. Hover over the output or open Enhance or Info to check the current target or fallback. Info temporarily replaces the status line. Both settings default to off.

**Output FPS** counts source frames presented plus generated frames presented. Capture FPS counts incoming samples, including repeats. The four counters round independently, so the sum can differ by one.

**画面比例** (Aspect) sets how the image fills the window: **适应画面** (fit) shows the whole image, **填满窗口** (fill) keeps the ratio and crops the overflow, and **拉伸填满** (stretch) fills the window and may distort the ratio.

Use `⌘1` for Enhance, `⌘2` for Color, `⌘,` for Settings and `⌘I` for Info. Repeat a shortcut to close that panel. Each press of `Esc` closes the editor first, then Info, then full screen.

Use `⌘S` to save a frame, `⌘R` to start or stop recording and `⌘⇧M` to mute monitoring. Double-click the picture or press `⌃⌘F` to toggle full screen. In full screen, idle controls and the pointer hide after three seconds and return on movement.

### Access checks

Open **Settings → Access checks** to review Camera, Microphone and Screen Recording for this copy of MoniView. The view distinguishes optional capabilities from inputs currently in use. Select the relevant input for the first prompt. Use each Settings button to review access, then return to recheck. An unconfirmed screen grant can mean access has never been requested. Use the app icon or Finder link if macOS offers an Add button. Press Escape to return to Capture settings.

Drop a folder into the check area or choose one to test creating and removing a temporary empty file. A successful check sets the starting folder for both save panels until cleared or quit. You still confirm each save. Retest after reconnecting an external volume.

## Save the current frame

Choose **File > Save Current Frame…** (`⌘S`) to save a PNG named `MoniView-YYYYMMDD-HHmmss.png` by default. The frame and picture settings are captured when you invoke the command, not when you finish choosing the destination. PNG processing and writing run off the capture/render queues; only one save operation is allowed at a time.

The PNG contains the whole source-resolution frame with the current color adjustments and source-resolution sharpening, using the same `VideoImageProcessor.recordedImage` path as processed recording. It does not include AI/MetalFX scaling, fit/fill/stretch presentation, or on-screen controls. The recording-only **Record color and sharpening** switch does not disable picture processing for snapshots. Cancelling the save panel writes nothing; replacement writes are atomic. No signal disables the command.

## Preview and frame rate

MoniView sets both the device and the video connection frame duration, so a device configured for 60 FPS is not left with a connection still running at 20. When the resolution changes and the current frame rate is not supported, it uses the highest rate the new format offers.

The info card reports the actual buffer size and pixel format, capture and render frame rates, audio level, and software processing time. That time spans the video callback through the GPU completion callback, before the final main-thread hop; it does not include HDMI device, capture card, or display scan-out latency. Repainting the same captured frame for a settings change is not counted as another video frame. Capture drops and recording omissions are separate counters.

When the window is minimized or fully occluded by another window, preview rendering pauses while capture, recording, and audio monitoring continue.

See [performance notes](docs/PERFORMANCE.md) for the pipeline, observed device samples, and measurement limits.

## Honest upscaling

MetalFX is a spatial upscaler that needs no multi-frame history, so it cannot create detail the capture signal never contained. The optional AI method uses Apple's on-device low-latency super-resolution model (macOS 26+); it reconstructs plausible detail per frame, but it is still not the capture's true resolution. Experimental interpolation is a separate, off-by-default preview feature; see the interpolation section below.

- **AI super-resolution** uses Apple's VTLowLatencySuperResolutionScaler on macOS 26 or later, falling back to MetalFX/Lanczos while the model loads, when unsupported, or when no supported factor fits the processing-size cap. Check the actual engine in the info card.
- **MetalFX** uses the system spatial upscaler on supported GPUs.
- **Lanczos** is the compatibility path, used automatically when the device does not support MetalFX or the requested scale exceeds its current limits.
- Targets are original, 1080p (long edge 1920), 2K (long edge 2560), 4K (long edge 3840), and Match Display. Other aspect ratios keep their own ratio. Match Display uses the display's backing-store size; scaled desktop modes do not guarantee a one-to-one mapping to physical panel pixels.

In low latency mode the target is an upper bound on processing size, additionally bounded by the visible image size. Thus 2K and 4K may resolve to the same processing size. The info card shows the size actually produced. With vsync off, tearing is possible; turning low latency off restores display synchronization and full target-size processing. Neither mode changes the capture input resolution.

These options affect the live preview only.

## Recording

By default a recording includes the selected color adjustments and sharpening at the original resolution. It does not include GPU scaling or the on-screen UI. Because sharpening is applied at the source resolution while the preview may sharpen after MetalFX or Lanczos scaling, a recording is not a pixel-for-pixel copy of the scaled preview. Turn off **录制预览色彩和锐化** (Record color and sharpening) in settings to save the untouched source instead. H.264 encoding uses the system encoder through AVFoundation, which may be a hardware or software encoder; a hardware encoder is not guaranteed. Audio (when present) is AAC, and the container is `.mov`.

Recording audio uses one FIFO capped at approximately two seconds of media (and timestamp span), with a secondary packet-count safety limit. Temporary encoder backpressure retains audio in order; over-budget audio is discarded oldest-first and counted. Source timestamps are preserved. Stopping allows up to two seconds for the audio tail to drain before reporting any remaining drops; MOV finalization follows separately. This is a recording buffer, not an added audio-monitoring delay. The queue's standalone checks run with `./Scripts/test-audio-buffer.sh`; live audio continuity and encoder backpressure still require a capture-card test.

## Measured device limits

On the development machine, a Jemdo Video USB capture device exposed a highest capture format of 1920×1080 at about 60 FPS, and no 4K capture entry was present. HDMI input or passthrough capability and the USB capture output capability can differ; follow the formats the device actually reports. Other capture cards still need to be verified on their own hardware.

This is what one device reported under test, not a general performance claim.

## Privacy

Camera access is required for a selected UVC capture card or manually selected camera. Microphone access is only required to monitor or record audio. MoniView processes media locally without telemetry or automatic uploads. Settings store device identifiers locally; Help links open GitHub in your browser, and voluntarily submitted feedback is handled by GitHub. The app bundles a privacy manifest (`PrivacyInfo.xcprivacy`) that declares no tracking and no collected data. Exported media is written to the file you choose in the save panel, and the diagnostics snapshot is written to `~/Library/Logs/MoniView/diagnostics.json`; both stay local. Capture card serial numbers, device identifiers, and diagnostic logs can be personally identifying, so do not attach them to public issues. See [docs/PRIVACY.md](docs/PRIVACY.md) for the full statement.

## Platform and roadmap

MoniView is macOS only today. It is built as a locally signed development app, not a notarized or Mac App Store build, so the current artifact is not Store-submittable; see [docs/APP_STORE.md](docs/APP_STORE.md) for the distribution checklist and the remaining gaps. An iPad version would need a separate UIKit touch target, audio playback adaptation, and its own signing; a Mac `.app` cannot be installed on iPad. The iOS version is not part of this repository, and later versions may be closed source. Existing releases keep the license they shipped with.

The planned direction is shared media/model code with small native platform shells, not a larger desktop control panel. Existing reusable seams and remaining platform dependencies are documented in [platform boundaries](docs/PLATFORM_BOUNDARIES.md); no iPad target is implemented by this review.

## References

Reference material for the capture and rendering approach. No third-party code was copied. OBS Studio is licensed GPL-2.0-or-later; its source was reviewed for design ideas, but no code was copied.

- Apple: [Technical Note TN2445 — Handling Frame Drops with AVCaptureVideoDataOutput](https://developer.apple.com/library/archive/technotes/tn2445/_index.html)
- Apple: [CAMetalLayer](https://developer.apple.com/documentation/QuartzCore/CAMetalLayer) and [nextDrawable()](https://developer.apple.com/documentation/QuartzCore/CAMetalLayer/nextDrawable())
- OBS Studio: [mac-avcapture plugin](https://github.com/obsproject/obs-studio/tree/master/plugins/mac-avcapture) (GPL-2.0-or-later)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for build and privacy ground rules, and [CHANGELOG.md](CHANGELOG.md) for release history. A build-only workflow is available for manual runs; it is not triggered on push or pull request.

See the [local work index](docs/LOCAL_WORK_INDEX.md) for the recorded closeout status, next steps and limits. The [engineering review](docs/REVIEW.md) and [local AI handoff](docs/LOCAL_AI_HANDOFF.md) are historical records; detailed native results remain in [LOCAL_VALIDATION.md](docs/LOCAL_VALIDATION.md). Source review and Linux tests are not a macOS build or a performance certification.

## License

All rights reserved. Source is published for viewing; use, modification and redistribution require prior written permission. See [LICENSE](LICENSE). Earlier MIT releases retain their original permissions. Public visibility does not make this an open-source license; GitHub viewing/forking rights still apply.

### Native validation

See [the local validation record](docs/LOCAL_VALIDATION.md) for the tested Mac, capture device, build commands and remaining gaps. The device chooses from its advertised formats and precise rates; switching audio reasserts the requested video format. Compatibility with every UVC card is not certified. A 4K HDMI input specification is not proof of 4K USB capture; processing targets do not change capture resolution.

### Experimental frame interpolation

Available engines depend on runtime capabilities. Flow Beta uses this app's own Metal optical-flow engine; the other tiers use VideoToolbox where supported. There are no LSFG code or model weights in Flow Beta. Turning on Smooth motion also turns on Force interpolation attempts; valid input, screen refresh limits and presentation deadlines still apply. Standalone AI super-resolution pauses during interpolation and becomes eligible again when it is turned off.

Enhancement presets are Smoothness (strength 0.60, Match Display bounded to the visible viewport), Quality (0.80, Match Display), and Native enhancement (1.00, Match Display, interpolation off). Smoothness keeps MetalFX enlargement on source frames. A measured presentation shortfall can temporarily reduce only the generated frames' spatial pass; full processing returns after sustained recovery with display headroom. The Flow scheduler uses measured completion cost without an extra fractional-slot reserve. Smoothness and Quality apply complete combinations: enhancement on, their interpolation engine on and force attempts on. Smoothness defaults to capture cadence (Follow off); Quality defaults to distinct content cadence (Follow on). Native enhancement turns interpolation off. Editing any covered control afterwards marks the panel as custom; re-picking a preset reapplies its whole combination. Scaling target remains independent of strength.

Interpolation overload does not reduce source-frame spatial quality: the selected enlargement target and existing low-latency viewport bound stay in effect. Low can reduce midpoint inference resolution; High/Medium retain their advertised limits. Force continues successful deadline-safe attempts without repeatedly pausing and warming up. Actual GPU errors and presentation deadlines still apply. If the latest sample has no generated presentations, Enhance and Info hide the old target and show a reason when available.

Capture FPS is independent of the content estimate and interpolation Follow. Follow on pairs distinct content timestamps: a 30 FPS game in 60 FPS capture targets 30×2=60. Follow off pairs capture timestamps and may target 60×2=120, including repeated content; this does not provide 120 unique game frames. Input estimation runs independently of drawing and returns unknown for stale/static evidence. Capture choices never automatically decrease under Follow. This is an estimate, not internal game telemetry.

For games with a stable 30 fps cadence in a 60 fps input, try Flow Beta with **Follow content cadence**. The panel can suggest this when the stable content estimate is near half or one third of the capture rate. It never changes the cadence setting automatically. Flow checks fine motion during pans and protects narrow stationary strokes such as reticles. Semi-transparent overlays, cuts and occlusions remain difficult. For timing-sensitive play, try Native enhancement with interpolation off.

Flow can generate two intermediate phases for low-rate content such as 20 FPS (3×). Integer 3× is not a variable20–30→constant60 resampler. In build 133, synthetic fixtures passed 20→60 with both 60 Hz and 120 Hz sampling, 30→60 switch/restart, and the strict 60→120 gate (28/30 windows, 117.70 FPS on the development Mac). The real ScreenCaptureKit window fixture also passed steady, static-resume and source-restart windows at about 20 source + 40 generated frames (three-sample mean 60.23 FPS, P95 25 ms). These are scoped display measurements, not a guarantee for every source or machine. See [current validation](docs/LOCAL_VALIDATION.md), [window-cadence plan](docs/WINDOW_CADENCE_PLAN.md), [processing rules](docs/FRAME_INTERPOLATION.md) and [next beta plan](docs/NEXT_BETA.md). A Mac window can also be selected through ScreenCaptureKit; a fitted-overlay candidate is available for same-display ordinary windows and remains experimental; iPad is not implemented.

### Fitted local window preview (experimental)

In Capture settings, select a running Mac window and choose **Fit over source window (experimental)**. The existing preview follows a fully visible ordinary source window on the same display; mouse clicks pass to the source. Use the menu bar MoniView icon or Dock to return to controls. Moving follows the source; resizing briefly reveals it until fresh matching-size capture arrives. Recording/fullscreen/cross-display cases are excluded. Other overlapping windows and app/Space changes exit the mode. The source app must keep running; reduced GPU load or universal game compatibility is not promised. Runtime acceptance is documented separately in [LOCAL_VALIDATION](docs/LOCAL_VALIDATION.md).
