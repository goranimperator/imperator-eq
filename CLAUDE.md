# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Build & Run

```bash
make install           # arm64 release build, signs, installs to /Applications/Imperator EQ.app and opens it
make build             # the same build into build/Imperator EQ.app, nothing installed
swift build            # Debug build only (no app bundle)
open "/Applications/Imperator EQ.app"
"/Applications/Imperator EQ.app/Contents/MacOS/ImperatorEQ" --about-check   # brandbook gate
open -n -a "Imperator EQ" --args --engine-check --report /tmp/engine-check.json   # audio path gate
```

Releases are `make release VERSION=x.y.z` from the shared `imperator.mk`, as in every Imperator
app (README's Release section): tag `vx.y.z` (a fourth part, `x.y.z.w`, is fine:
`UpdateChecker.isNewer` compares every part), title `Imperator EQ x.y.z`, asset
`Imperator-EQ-x.y.z.zip`, and `CFBundleVersion` equal to the commit count including the release
commit. The release notes are `release-notes.md`, rewritten for each release. `imperator.mk` is
generated from the brandbook template: change it there, not here.

The Makefile's `build` runs `swift build -c release --arch arm64`, assembles the .app bundle (copies Info.plist and AppIcon.icns) and codesigns it; `install` copies it to /Applications and opens it. The codesign step is mandatory: without it Gatekeeper blocks the app.

Two things in the build are load-bearing and must not be simplified away:

- **SDK stamp.** `-Xlinker -platform_version -Xlinker macos -Xlinker 27.3 -Xlinker <sdk>` stamps `LC_BUILD_VERSION` with the current SDK and a deployment target of macOS 27.3, the minimum of every Imperator app (macOS 14.2 added Core Audio process taps; the app runs on Apple silicon only). AppKit picks which generation of a control to draw from that `sdk` field, and SwiftPM otherwise stamps it with the deployment target. Verify with `otool -l <binary> | awk '/LC_BUILD_VERSION/,/^$/'`: it must read `minos 27.3` and the current `sdk`. `MIN_MACOS` in the Makefile, `platforms:` in Package.swift and `LSMinimumSystemVersion` in Info.plist must stay equal; the build stops when they differ.
- **Stable signing identity.** The app signs with `Imperator Dev`, not ad-hoc. An ad-hoc designated requirement is the cdhash, which changes every build, so macOS treats each update as a new app and drops its TCC grants. This app needs the System Audio Recording grant (see below), so ad-hoc would mean re-granting on every update. Override with `CODESIGN_IDENTITY=...`.

There are no tests and no linter configured. Three gates are built into the binary (the third, `--tone-check`, is described under Key Files):

- `--about-check` builds the About panel and measures it against brandbook 10.2 and 10.3, printing `ABOUT_PANEL_OK` on success.
- `--engine-check --report <path>` runs the real `TapPipeline` headless and writes JSON: start/stop cycles (tap and aggregate counts must return to the baseline; the HAL drops destroyed objects from its lists about 12 ms after the destroy call returns, so count after it settles), the tap's readback (private, `mutedWhenTapped`, this process excluded), and levels per phase once a tone arrives from another process (flat, 1 kHz +12 dB, and a tail after the tone ends that must read silence). `--mode soak --seconds N` runs flat for N seconds instead. Launch it with `open -n` so TCC applies the app's own grant; a process started from a terminal is attributed to the terminal. Quit the app first: two taps on one device play the sound twice.

## System Audio Recording permission

Reading a process tap needs the **System Audio Recording Only** grant (TCC service `kTCCServiceAudioCapture`, Info.plist key `NSAudioCaptureUsageDescription`, both confirmed in `tccd`). It lives in System Settings > Privacy & Security > Screen & System Audio Recording; `SystemAudioAccess.settingsURL` opens exactly that pane. The app does not need microphone access and does not declare it.

There is no public API to read or request this grant. A tap without it reads silence, and a tap set to mute the apps it captures would then leave the Mac silent, so the state has to be known before starting. `SystemAudioAccess` looks up `TCCAccessPreflight` and `TCCAccessRequest` in the private TCC framework at runtime (0 granted, 1 denied, otherwise not asked). If they disappear, the status is `.unknown` and the engine starts anyway, letting macOS prompt on first read.

`AudioEngine` polls the status every 2 s while the switch is on, so a switch flipped in System Settings takes effect without a restart, and a revocation while running stops the engine (which unmutes the apps) instead of leaving them muted behind a silent tap.

## Never block the main thread on CoreAudio

Creating a tap, an aggregate device or an IOProc, and starting IO, all wait on coreaudiod, and some wait on a permission decision. Done in `applicationDidFinishLaunching`, that wait freezes the app before the status item is ever drawn. Everything that builds, changes or tears down the pipeline runs on `EngineController`'s serial queue. Plain property reads (device lists, the default output, UIDs) are fine on the main thread.

Do not add `kAudioAggregateDeviceTapAutoStartKey` to the aggregate description: with it, `AudioDeviceStart` waits until an app starts playing.

## Architecture

Imperator EQ is a macOS menu bar app (LSUIElement, no Dock icon) that applies a system-wide 10-band parametric EQ. It reads what apps send to the default output through a Core Audio process tap, processes it through an AUNBandEQ Audio Unit, and writes it back to the same output.

### Audio Signal Chain

```
apps -> CATapDescription(excludingProcesses: [this app], deviceUID: default output, stream: 0)
        private, mutedWhenTapped
     -> private aggregate device (main sub-device = that output, tap drift-compensated)
     -> IOProc: deinterleave -> AUNBandEQ (10 bands, +/-12 dB, 1 octave, + bass/mid/treble/presence) -> warmth -> mono -> gain, balance -> limiter
     -> aggregate output stream 0 = the same device stream
```

Measured with `--engine-check` on the built-in speakers: flat EQ is exactly unity (0.00 dB), a 1 kHz band at +12 dB measures 12.00 dB, the tail after a tone ends reads digital silence (no feedback), and 256 frames per cycle adds 15.6 ms between capture and output.

### Key Files

- **AudioEngine.swift**: `@MainActor` state for the panel (`EngineState`), the device list, the permission, and the system events that trigger a rebuild (default output change, coreaudiod restart, wake, and a device list change while the last start failed). `EngineController` in the same file owns the pipeline on its own queue and coalesces requests through a locked mailbox. A failed start, and a stall (IO callbacks that stop for 4 s, or never start), go through one capped retry: 0.5, 1, 2, 4, 8 s, then nothing until the switch, the output or the device list changes. IO that is moving resets the count. A device listener rebuilds only the pipeline it was registered for
- **TapPipeline.swift**: The tap, the private aggregate, the IOProc and the EQ unit, plus `RenderContext`, the real-time render. Read its header comment before changing a design decision; each one is load-bearing
- **SystemAudioAccess.swift**: Permission status and request through the TCC lookup
- **CoreAudioDevices.swift**: AudioObject property helpers: `value(_:_:as:)` and `set` for fixed-size properties, strings, streams, the default output, and `PropertyListener`. CFString properties come back at +1 and are taken retained
- **EngineCheck.swift**: `--engine-check`
- **ToneCheck.swift**: `--tone-check`, offline proof that the CONTROLS knobs change the sound: Bass, Mid, Treble and Presence moved through the configured `AUNBandEQ` (60 Hz, 1 kHz, 10 kHz, and 4 kHz as well for Presence, which is a shelf from 2.5 kHz), Warmth's level and distortion, Gain's factor. Limiter's level and ceiling. Prints `TONE_CHECK_OK`
- **KnobView.swift**: `ControlFace`, the dark grey face with a faint rim that the knobs and the thumbs of the band and balance sliders share (Goran, 2026-12-20), and the CONTROLS knobs. Vertical drag (10 pt a step, Shift 4x finer), Option-click or double-click resets to 0, bipolar ranges draw from 12 o'clock. One tick per step the knob can stop on (21 for -10...10, 11 for 0...10), the long ones every fifth. The dot is `.secondary`, the slider thumbs' grey, because brand red alone is too dim on the panel
- **EQStore.swift**: `@MainActor ObservableObject` with all UI state (`bands`, `balance`, `controls`, `isEnabled`, `presets`). Persists to `state.json`/`presets.json` in Application Support. Auto-saves via Combine debounce (1s)
- **AppDelegate.swift**: Status bar item, the `MenuBarPanel` (340pt wide), Combine bindings from EQStore → AudioEngine. It owns no click or key monitors: the panel does
- **PopoverContentView.swift**: Main SwiftUI layout, every band 16pt at the sides and 12pt above and below (brandbook 4.1): header (the glyph pulled out by its measured 0.5pt margin, 9.1), the ACTIVATE row (the on/off switch, on its own row under the header and outside the part that fades; the row held to 16pt, 7.2), then the body: output devices, EQ bands, CONTROLS (knobs and an unlabelled balance slider), the Stereo/Mono row (the book's `SegmentRow` and `SegmentButton`, 7.20), PRESETS, and the update bar (Update preset, New preset and Reset preset as equal filled buttons, `PresetBarButton`: brand red for Update, the grey of an unselected choice for the others; `EQStore.revertToActivePreset`; shown with PRESETS closed when the active user preset differs from the sound, `EQStore.differs`; a Reset counts, and keeps the preset active). Then the UPDATES accordion and the footer (Open at Login at the left, About and Quit at the right, 9.2). Shared pieces: `SectionTitle`, `ResetButton` for EQUALIZER and CONTROLS, `CollapsibleHeader`, `ActiveDot` (the 13pt radio mark of a preset row, 7.5), `.brandSwitch()`, `.listRow`. No scroll view and no height cap: `.fixedSize(horizontal: false, vertical: true)` makes the panel exactly as tall as its content, so expanding a section grows the window. With the switch off, everything between the ACTIVATE row and the footer fades as one (`offOpacity`, 0.3) and stays usable; no section dims itself
- **PresetManagerView.swift**: PRESETS: your own presets at the top (Goran, 2026-12-20), which reorder with Apple's own drag to reorder (`.reorderable()` on their `ForEach`, `.reorderContainer(for: EQPreset.self)` on the stack, brandbook 7.18) and `EQStore.reorderUserPresets`, then the built-in ones, which are not reorderable and stay below them. The view draws your own first and the built-in ones after them, each in the order `presets.json` holds them: `savePreset` puts a new preset first, so it lands at the top of the list, and `reorderUserPresets` deals yours back into their own slots and never moves a built-in one. Five rows tall at most, the count of the built-in presets, and a `ScrollView` past that. Rows (`PresetRowView`) follow 7.5: grip, radio mark and a 13pt name at the left, and on your own presets the Update pill, pencil and trash at the right, always shown. Move Up and Move Down for VoiceOver
- **DropLanding.swift**: a dropped preset glides into its place (brandbook 7.18). It wraps
  `performDragOperation(_:)` of SwiftUI's private drop view at runtime: private API, never dead code.
- **OutputDeviceView.swift**: OUTPUT DEVICE: one row per output, the chosen one marked by the switch at its right (7.5, the second kind of row); the row is the control and the switch takes no click
- **LaunchAtLogin.swift**: the one Open at Login value (brandbook 7.2), read from macOS off the main thread whenever the panel opens and whenever the app becomes active (one observer for the whole app; each read takes a ticket and only the newest may write, so a read started before a click cannot turn the switch back), and the footer's `LaunchAtLoginToggle`
- **PressedButtonStyle.swift**, **SegmentButton.swift**, **ActionButton.swift**: the book's plain button (opacity 0.7 only while pressed, 7.1), choice buttons (7.20) and grey filled button. No hover state anywhere in the app
- **MenuBarPanel.swift**: The menu bar surface, drawn by the app instead of by `NSPopover`. See the section below before changing any number in it
- **PanelIcons.swift**: plus, check and reset, stroked on a 24-unit grid as template images. Reset is a circle of 315 degrees, a short tail along its tangent and a right-angle arrowhead that flanks the tail, so no arm touches the circle
- **StatusItemIcon.swift**: The app glyph (six drawn bars), shared by the menu bar item (18pt) and the panel header (16pt)
- **Theme.swift**: `AppColors` enum with brand colors per Imperator brandbook
- **AboutPanel.swift**: Brandbook 10 About panel. `makePanel()` is split out of `show()` so the gate measures the real window. The SwiftUI view must carry a width but **no height**: an explicit height makes the content report its overflow and the window grows to match (292pt instead of 260pt)
- **AboutCheck.swift**: `--about-check`, the brandbook gate for that panel
- **UpdateChecker.swift**: the app-update check, ported unchanged from Imperator DockFolders but for its three constants (repo slug, app name, User-Agent name). Once a day it reads `releases/latest` for this repo and compares the tag numerically with `CFBundleShortVersionString`; a newer one opens the UPDATES accordion and shows one local notification per version (`notifiedUpdateVersion`), both opening only `https://github.com` pages. `UpdatesAccordion`, the last band above the footer divider and outside the part that fades, follows brandbook 7.4 for an app with no settings window: an UPDATES header, collapsed, `.secondary` whatever the status, **no animation** (the panel resizes its window at once, so an animated reveal leaves it open around a gap), and it opens itself once per launch the first time an update appears. Inside are the switch (`checkForUpdates`, on by default) and a status line with Download (when there is an update) and Check Now. Started from `applicationDidFinishLaunching`, so the `--*-check` gates, which exit in `main.swift` first, make no request. "Update" here means a new app release; the preset Update pill and the Update/New/Reset preset bar are a different thing

### CONTROLS knobs

Bass, Mid, Treble and Presence are bands 10 to 13 of the same `AUNBandEQ`: a low shelf at 120 Hz, a
2-octave peak at 1 kHz, a high shelf at 5 kHz (a shelf's frequency is its half-gain point) and a
second, lower high shelf at 2.5 kHz for Presence, 1.2 dB per knob step. Presence is modelled on an
amp's Presence control, which cuts the power stage's negative feedback at high frequencies: a broad
lift of the upper mids and treble (about 10 dB at 4 kHz, 12 at 10 kHz, under 0.4 dB at 1 kHz), so it
stacks with Treble above 5 kHz and differs from it below. The knob row is Gain, Bass, Mid, Treble, Warmth,
Limiter, Presence, seven at 42 pt (`KnobView` is drawn for 48 and scaled); `EQSettings.tone` is
in band order, so Presence is its fourth entry. Warmth is `Warmth.process` in the render: `x + w (0.2 x^2 - 0.1 x^3)` plus
a 3.5 Hz DC blocker (its coefficient set from the output's rate), so the level stays put and harmonics stop at 3x. Gain is the render's output factor
(Volume Boost was removed in its favour; a saved boost, in the state and in each preset, is moved into Gain once on load, and both files still write `volume: 1` so that 1.1.1 can read them after a downgrade). Limiter is `Limiter.process`, the last stage in the render (after Gain and
balance, in both the EQ path and the pass-through path): zero-latency peak limiter, linked
across channels, instant attack, 100 ms release, ceiling -0.2 dBFS, the knob driving up to
+12 dB into it. At 0 it is out of the path, so the flat-is-unity measurement still holds.
There is no auto pre-gain: with Limiter at 0, stacked boosts can clip. Mono (`Mono.process`, `EQStore.isMono`, saved in state and in presets; stereo is the default, and a preset without the key sets stereo) averages left and right on the EQ's output before balance; a pass-through cycle stays stereo.

### Critical Patterns

**Real-time audio thread safety**: The IOProc runs on the HAL's real-time thread. No allocation, no locks, no Objective-C in `RenderContext.render`. Counters and levels live in C memory (`RenderStats`) written with plain aligned stores and read without a lock; Gain, balance, warmth and the limiter drive likewise (`RenderParams`). When the EQ cannot run for a cycle, the tap is copied through unprocessed, never silence: the apps are muted while the tap is read.

**Own process excluded**: the tap excludes this app's process object, or it would capture its own output and feed back. `CoreAudioDevices.processObject(for:)` maps `kAudioObjectUnknown` to nil and the pipeline refuses to start without it.

**Private objects**: the tap and the aggregate are private, so other processes never see them and coreaudiod removes both when the app exits, even on `kill -9`, so a crash leaves nothing to clean up. The system default output is never changed by the engine. The output picker sets it the way macOS's own pickers do: the HAL does not move the alert device along, so `setDefaultOutputDevice` does when Sound settings play sound effects through the selected device (ByHost `com.apple.soundpref` `AlertsUseMainDevice`, unset meaning yes).

**Property listeners**: never `AudioObjectAddPropertyListenerBlock` for a listener that is removed again. Swift wraps the closure in a new block at every call and the HAL matches removals by block pointer, so the remove silently does nothing (measured: five add and remove rounds, five blocks firing). `PropertyListener` uses the function-pointer API, which matches on function and context.

**Idle sleep**: `CoreAudioDevices.allowIdleSleepDuringIO()` runs at setup. Without it coreaudiod holds `PreventUserIdleSystemSleep` for the aggregate the whole time the switch is on, silence included (`pmset -g assertions`), and a MacBook never idle-sleeps. It is per process: an app that plays keeps its own assertion.

**Settings reach the engine without a run loop hop**: `@Published` fires in willSet, so the EQ, balance, knob and stereo/mono values come straight from `CombineLatest4` of the publishers. A `.receive(on: RunLoop.main)` hop does not run while a slider tracks the mouse, and the sound then changes only on mouse-up.

**Microphone permission, not verified**: tccd shows coreaudiod preflighting `kTCCServiceMicrophone` for this app even for the speakers-only aggregate. On this Mac a grant left from the loopback-driver version answers it. A fresh install, and an output with inputs of its own (USB headset, audio interface), have not been tried. The app declares no microphone usage string on purpose.

**Headset microphones stay closed**: the aggregate lists the output device's own input streams first and the tap stream last (measured). `kAudioDevicePropertyIOProcStreamUsage` switches every input stream but the tap off, so a headset's microphone should never open. Designed that way, not yet tried on a real headset.

**On/off**: the switch stops and starts the whole pipeline. Off means no tap, no mute, native audio, not an EQ in bypass.

**Isolation (Swift 6, main actor by default)**: the target builds in Swift 6 language mode with `defaultIsolation(MainActor.self)`, so every declaration is `@MainActor` unless it says otherwise. What runs off the main thread is `nonisolated`: `EngineController` (not an actor; everything it touches runs on its serial queue), `TapPipeline`, `RenderContext` and the render's helpers (`Warmth`, `Limiter`, `Mono`, `RenderParams`, `RenderStats`, `EQSettings`), `CoreAudioDevices`, `PropertyListener`, the IOProc, render and listener callbacks, and the drawing of `StatusItemIcon` and `PanelIcons` (AppKit may draw an image on any thread). The TCC completion is `@Sendable` for the same reason. A closure handed to a C or Objective-C API from main-actor code takes the main actor without a word from the compiler, so new code on the engine queue or the HAL's threads goes in a `nonisolated` type.

**The only network traffic is the update check**: one `GET` a day to `api.github.com/repos/goranimperator/imperator-eq/releases/latest`, sending nothing but `Imperator-EQ/<version>` as the User-Agent. It is a deliberate, documented feature with an off switch, not stray network code: do not remove it, and do not widen what it sends. The notification permission is asked only when there is an update to report. It needs a release with a higher version to reach anyone, so a release that ships it, or anything users should hear about, must bump the version rather than overwrite the previous tag.

**Unmanaged reference bridging**: The IOProc and the EQ input callback receive the context via `Unmanaged<RenderContext>.passRetained()` / `.takeUnretainedValue()`. `TapPipeline.stop()` stops IO before it releases the context.

## Brandbook

Colors and UI must follow the Imperator Apps BrandBook (separate repo). Key rules:
- Color enum is `AppColors` (not `Theme`), brand color `#A01818`
- Never use bare `Color.accentColor`: always `AppColors.brand`
- Panel width: 340pt
- Dark mode forced: `NSApp.appearance = NSAppearance(named: .darkAqua)`
- `UserDefaults.standard.set(0, forKey: "AppleAccentColor")` at launch
- Toggle: `.switch` style, scale 0.55, tint `AppColors.brand`, `.labelsHidden()`, and **no** `.frame`. Brandbook 7.2: the switch is 54x24pt on macOS 27 and `scaleEffect(0.55)` gives 29.7x13.2, so a 36x20 frame is invisible padding that reads as a size guarantee it does not give. The layout frame stays 54pt wide after scaling, so a switch scaled from its centre draws 12pt inside its row's edge: at the right end of a row it scales from its trailing edge, `.brandSwitch(anchor: .trailing)` (the ACTIVATE row's switch, measured flush with the 16pt content edge)
- **Cursor: the system default everywhere.** No `.cursor(...)`, no `NSCursor` push or pop, no pointing hand, on links included. Goran's rule, and it overrides anything the brandbook says about pointer cursors
- Text on the panel is `.primary` or `.secondary`, never `.tertiary` at 10pt. Brand red measures 1.73:1 on the panel background, under the 4.5:1 caption text needs, so it carries no text that has to be read. The one exception is white on a brand red fill, 7.96:1: the chosen Stereo/Mono segment, the in-row Update pill and Update preset in the update bar
- **No hover state.** Nothing changes under the pointer: rows, buttons, knobs, the About link (brandbook 7.1 and 7.5)

## The menu bar panel

`MenuBarPanel` draws the menu bar surface itself. Do not put `NSPopover` back, and do not
round any of the numbers in that file: each one was measured against what macOS 27 draws.

- **The book's class, as it is.** `MenuBarPanel` is brandbook 6.1's class copied whole: 16.75pt `.continuous`, the corner of macOS 27.3's own menu bar panels, its top edge on the menu bar's bottom edge (the status item window's `frame.minY`), a local click monitor that closes it on a click in the app's own windows, and an `isolated deinit`. A change to it belongs in the book first.
- **Opened active and key.** `showPanel` reads Open at Login again, shows the panel, then `NSApp.activate(ignoringOtherApps: true)` and `panel.makeKey()`. Never `NSApp.activate()`: macOS turns that request down on a click on the icon, and the panel hides before it is drawn (brandbook 6.1).
- **No arrow and no animation.** macOS 27 puts its own menu bar panels up and takes them down
  instantly (`animationBehavior = .none`), and Control Centre's Wi-Fi panel is a plain rounded
  rectangle with no arrow.
- **`isFloatingPanel` before `level`.** Setting `isFloatingPanel` resets the level to floating (3), under the Dock and the menu bar, so it goes first and `.popUpMenu` (101) after it.
- **`close()` is an override.** A `close(_ sender: Any? = nil)` is a second method, and every plain `close()` call reached NSWindow's instead, leaving both monitors installed: Escape was swallowed across the app. The monitors also ignore a panel that is not visible or has a sheet attached, and Escape from another window or a sheet passes through. `close()` ends a sheet left attached, which would otherwise come back on the next open. The same file lives in the other Imperator menu bar apps (AirDrop, CRT Overlay, DefaultBrowser, Docks, FinderTerminal, FreeGames, HotCorners, Island, MenuBarFolders, RetroPong, WidgetClock), and these fixes are ported to all of them; a change here belongs in every copy.
- **The panel owns the dismissal.** Its global click monitor skips clicks inside its own frame
  and inside the status item's window, because the first click into an inactive accessory app
  reaches a global monitor too and would otherwise close the panel out from under the click, or
  race the status item's toggle and reopen what it just closed. A local monitor takes Escape,
  and `canBecomeKey` is overridden because a borderless panel refuses key status by default.
  The app going to the back (Cmd-Tab, another app in front) closes the panel on
  `didResignActiveNotification`, monitors and all. `hidesOnDeactivate` is false: a panel AppKit
  hid kept its monitors, and every click in every other app woke this one. A click on the
  status item resigns the app too, before the item's action arrives (macOS 27 hosts status
  items in a scene of their own), so the panel stays open while the mouse button is down over
  the item and lets the item's toggle close it (brandbook 6.1).
- The surface is `NSVisualEffectView` with `.popover` material and `.behindWindow` blending.
  The SwiftUI content lays `AppColors.popoverBackground` over it.

The measurements behind the corner and the top edge are in the brandbook (6.1 and 13).

## Conventions

English only in code, comments, docs, commit messages and release notes, even when the
conversation is in Swedish. No em or en dashes anywhere. Never commit or push without Goran's
explicit word in that message.

## Dependencies

Zero external Swift packages. Icons are SF Symbols (pencil, trash, the chevrons and the preset radio mark), except four drawn in code as template images: the menu bar glyph in `StatusItemIcon.swift`, plus, check and reset in `PanelIcons.swift` (brandbook 7.21). No icon set, no third-party notice. Uses only Apple frameworks: CoreAudio (process taps), AudioToolbox, AppKit, SwiftUI, Combine, ServiceManagement, Observation, UserNotifications, ObjectiveC, os. Two things rest on private API: the TCC lookup in `SystemAudioAccess`, and `DropLanding`, which wraps `performDragOperation(_:)` of SwiftUI's private drop view at runtime. Without either the app still works: the engine starts and lets macOS prompt, and a drop lands with a jump.
