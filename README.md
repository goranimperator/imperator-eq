<p align="center"><img src="Resources/AppIcon.png" width="128" alt="Imperator EQ"></p>

# Imperator EQ

A system-wide 10-band parametric equaliser for macOS, living in the menu bar.

macOS has no built-in EQ for system output. Imperator EQ adds one: it takes the sound apps send
to your current output, runs it through an equaliser, and plays the result on that same output.
It needs no driver and no per-app setup.

Requires macOS 27.3 or later on Apple silicon. Built and tested on macOS 27.3.

Install at your own risk. The app is not notarized and carries no Apple Developer signature,
so macOS cannot vouch for it. It is provided as is, with no warranty, under the MIT license.

<p align="center"><img src="docs/screenshot.png" width="340" alt="The Imperator EQ panel: ACTIVATE, the output device, ten EQ bands, seven CONTROLS knobs, balance, Stereo and Mono, and the preset list"></p>

## What it does

- 10 EQ bands from 32 Hz to 16 kHz, plus or minus 12 dB each
- Seven knobs in the CONTROLS section: Gain (-10 to +10, about 12 dB either way), Bass, Mid
  and Treble (each -10 to +10, about 12 dB either way), Warmth (0 to 10, a little harmonic
  saturation that makes thin audio sound fuller without making it louder), Limiter (0 to
  10, louder and denser with no peak ever above -0.2 dBFS, which also stops stacked boosts
  from clipping) and Presence (-10 to +10, a broad lift of the upper mids and treble from about 2.5 kHz
  up, like an amp's Presence control: brighter and more bite, or softer)
- Left/right balance, and a Stereo/Mono choice above the presets (mono plays the average of
  both channels on both sides, for one earbud or hard-panned tracks)
- Named presets you can save, rename, reorder and delete. Yours sit at the top of the list,
  the built-in presets below them. Drag one of yours by the grip at its left, with macOS's own
  drag to reorder: it lifts, the others slide out of its way, and when you let go it glides into
  its place. The list shows five rows and scrolls past that. The active one is named next to PRESETS, even with the list closed. A preset keeps the bands, the
  knobs, balance and Stereo/Mono. When the sound moves away from the active preset, a red
  **Update** pill appears on its row. With PRESETS closed, three buttons at the bottom of the
  panel take over: **Update preset** saves into it, **New preset** saves the sound as a new
  one, and **Reset preset** goes back to what the preset holds
- Picks the Mac's sound output from the panel, the same setting as the Sound menu, with
  sound effects moving along when Sound settings play them through the selected device
- Runs in the menu bar with no Dock icon, and can open at login

## Install

Download the zip from the [releases page](https://github.com/goranimperator/imperator-eq/releases),
unzip it, and drag `Imperator EQ.app` into `/Applications`. The app is signed with a
self-signed certificate rather than notarized, so Gatekeeper blocks the first launch: the
dialog says Apple could not verify the app and offers only **Move to Trash** and **Done**.
Choose **Done**. On current macOS a right-click and **Open** no longer gets past it, so clear
the quarantine flag once instead, typing the command rather than pasting it from a chat
window (a pasted line can carry curly quotes and fail with "No such file"):

```bash
xattr -dr com.apple.quarantine "/Applications/Imperator EQ.app"
```

An update you download later meets the same dialog, so run the command again after each one.

The app installs nothing else and never asks for an administrator password.

## Permissions

**System audio recording.** To process what your Mac plays, the app has to read it first,
and macOS asks before it lets any app do that. The prompt appears the first time the switch
in the panel is on. The app records nothing and keeps no audio: the sound goes through the
equaliser and straight back out. It does not open the microphone. On an output that has one
of its own, like a headset, the app switches that microphone stream off before it starts;
that case has not been tried on a real headset yet.

While the switch is on, macOS shows its recording indicator for Imperator EQ in the menu bar
and lists the app in Control Center, because reading what the Mac plays counts as recording
system audio. Nothing is saved anywhere. Turn the switch off and the indicator goes away.

Until you allow it, the panel says it is waiting, and your sound plays as normal. If you
turned it down, the panel has a button to the right place: **System Settings > Privacy &
Security > Screen & System Audio Recording**, in the **System Audio Recording Only** list.
The app notices the change within a couple of seconds, with no restart.

Only that last list matters to this app. It does not need the screen recording permission in
the list above it.

macOS offers apps no public way to read this permission's state, so the app asks the
system's privacy service (TCC) directly. If a future macOS removes that, the app falls back
to starting the EQ and letting macOS show its own prompt.

**Notifications.** Asked the first time there is a newer version to tell you about, never at
first launch. Allow it and you get one notification per new version; deny it and nothing
breaks, the new version still shows under **UPDATES** in the panel.

**Network.** One request a day, the update check: a `GET` to
`api.github.com/repos/goranimperator/imperator-eq/releases/latest`. It sends nothing but the
app's name and version as the User-Agent GitHub requires. No telemetry, no analytics, nothing
about you or what you play. Turn it off with **Check for updates** under **UPDATES** at the bottom of the panel.

## Use

Click the waveform icon in the menu bar to open the panel. The **ACTIVATE** switch under the
header turns processing on and off. With it off, everything between it and the footer fades, but
it all still works, so you can set the sound up before turning the EQ on. From the top, the
panel has the output list, EQUALIZER, CONTROLS, the Stereo/Mono row and PRESETS.

Drag the band sliders to shape the sound, or pick a preset; the sound changes while you
drag. **Reset** returns every band to flat, and the one in CONTROLS puts every knob back at 0
and centres balance. The CONTROLS knobs turn like Logic Pro's: press
and drag up or down, hold Shift for finer steps, and Option-click or double-click a knob to
put it back at 0. Turning a knob shows its value. The balance slider sits under the
knobs, with L and R at its ends; it snaps to the middle. Stereo is the default; a preset
saved in mono switches to mono when you pick it.

Change anything while a preset you saved is active (a band, a knob, balance, Stereo/Mono,
or either Reset) and the panel offers to save it into that preset: the **Update** pill on
its row, or **Update preset** at the bottom when PRESETS is closed. Next to it, **New
preset** saves the sound as a new one instead, and **Reset preset** drops the changes. Clicking the preset itself instead
goes back to what it holds. The built-in presets cannot be changed, so they get neither.

The output list sets the Mac's sound output, the same setting as the Sound menu, and the EQ
follows it. **Open at Login** starts the app with the Mac.

**Updates.** Once a day the app asks GitHub whether a newer release is out. When there is one,
the **UPDATES** section at the bottom of the panel opens by itself, once each time the app
starts, and the app sends one notification. **Download** in that section and the notification
both open the release page. Installing is up to you, and a downloaded update meets Gatekeeper
like the first install: choose **Done** and run the `xattr` command from Install again. The
**Check for updates** switch under **UPDATES**, the last section of the panel, turns the daily check off, and **Check Now** checks
straight away, even with the switch off.

### Upgrading from 1.1.1

The Volume Boost slider is gone; the Gain knob does the same job. A saved boost moves into
Gain once, both in the current settings and in each preset, at the same level within Gain's
range of about 12 dB either way (200 % becomes Gain +5; anything under 25 % lands on -10).
The settings files stay readable by 1.1.1, so going back to it loses the knobs and Stereo/Mono
but not your presets.

## The menu bar panel

The panel is drawn by the app, not by `NSPopover`. macOS 27 draws its own menu bar panels as
plain rounded rectangles with no arrow and no open or close animation, set on the menu bar's
bottom edge, and `NSPopover` draws neither that shape nor that corner and offers no way to set
one. Like the system's panels, this one opens and closes at once, and it closes when another
app comes to the front, for example with Command-Tab. The panel is the Imperator brandbook's own class, with the 16.75pt continuous corner of
macOS 27.3's menu bar panels; the measurements are in the brandbook (sections 6.1 and 13).

## How it works

The app uses a Core Audio process tap to read other apps'
audio. The tap sits on the current output device and takes everything apps send to it,
except the app's own sound. The app reads the tap through a private aggregate device whose
only other member is that same output, runs each block through Apple's `AUNBandEQ` Audio
Unit, applies the CONTROLS knobs and balance, and writes the result back to the output.

```
apps -> tap on the default output (apps muted while the tap is read)
     -> private aggregate device
     -> IOProc: AUNBandEQ (10 bands + bass, mid, treble, presence), warmth, mono, gain, balance, limiter
     -> the same output device
```

A few properties follow from that design:

- The system output never changes. Volume keys and the Sound menu work on the real device,
  as they do without the app.
- Apps are muted only while the app reads the tap. Quit it, turn the switch off, or have it
  crash, and the apps play directly again at once. The tap and the aggregate device are
  private to the app, and macOS removes both when the app exits, so nothing is left behind.
- The tap covers only the output device the app plays to. An app that sends its sound to a
  different device keeps playing there, untouched.
- When the default output changes, for example when headphones connect, the app rebuilds
  the tap on the new device. If the new device refuses at first, as one that is still
  connecting can, the app tries again after 0.5, 1, 2, 4 and 8 seconds, and once more
  whenever a device is added or removed. Until then the sound plays as normal.
- The Mac can still go to sleep with the switch on. The app tells macOS that its own audio
  should not keep the Mac awake; an app that is playing keeps it awake, as it always does.
- The app adds about 16 ms between an app and the speaker: 256 frames per cycle, measured on
  the built-in speakers at 44.1 kHz as output time minus capture time.

The setup work waits on the system's audio service, so it all runs on the engine's own
queue. The menu bar item stays responsive while it runs.

## Build

```bash
make install
```

That runs an arm64 release build, assembles `build/Imperator EQ.app`, signs it, and copies it to
`/Applications`. `make build` stops before the copy, `make dist VERSION=x.y.z` writes the zip
into `dist/`. Signing is not optional: Gatekeeper blocks an unsigned bundle.

`swift build` on its own produces the binary without the app bundle, which is enough for
checking that the code compiles but not for running the app.

Two things the build does that are easy to miss:

- It stamps the binary with the current SDK through `-Xlinker -platform_version` while keeping
  the deployment target at macOS 27.3. AppKit picks which generation of controls to draw from
  that stamp, so the app draws the controls of the SDK it was built with.
- It signs with the stable `Imperator Dev` certificate rather than ad-hoc. An ad-hoc signature's
  designated requirement is the code hash, which changes on every build, so macOS would treat
  each update as a different app and drop the system audio recording permission. Override
  with `CODESIGN_IDENTITY` if you are building on a machine without that certificate.

Three self-checks are built into the app. The first measures the About panel against the
brandbook instead of trusting its own constants:

```bash
"/Applications/Imperator EQ.app/Contents/MacOS/ImperatorEQ" --about-check
```

The second runs the real audio path without the menu bar item and writes what it measured to
a JSON file: start and stop cycles, EQ gain, timing, and the tap's settings. It records levels
and counters, never audio. It has to be launched through `open`, so macOS applies the app's
own permission, and the app must not be running at the same time, or two taps would play the
sound twice:

```bash
open -n -a "Imperator EQ" --args --engine-check --report /tmp/engine-check.json
```

It waits for sound to arrive before it measures, so play something while it runs.

The third renders test tones offline through the same EQ the app runs and prints what each
CONTROLS knob does to them, in dB and in harmonic distortion. It needs no permission and plays
nothing:

```bash
"/Applications/Imperator EQ.app/Contents/MacOS/ImperatorEQ" --tone-check
```

There are no tests and no linter.

## Release

Write the release notes in `release-notes.md` and commit everything first. Then run
`make release VERSION=x.y.z`, the release part every
Imperator app shares (`imperator.mk`). It refuses a dirty tree, an untracked file in `Sources`
or `Resources`, a version that is not newer than the last tag, and a tag that exists. It sets
`CFBundleShortVersionString` and `CFBundleVersion` (commit count plus the release commit),
builds, zips, commits, tags, pushes and publishes the GitHub release:

```bash
make release VERSION=x.y.z
```

Check the zip people download rather than the bundle in the repo: unzip it and run
`codesign --verify --strict` on the app inside.

## Layout

| Path | What lives there |
| --- | --- |
| `Sources/ImperatorEQ/main.swift` | Entry point and the three self-checks |
| `Sources/ImperatorEQ/AppDelegate.swift` | Status item, panel, bindings |
| `Sources/ImperatorEQ/MenuBarPanel.swift` | The menu bar surface, drawn by the app rather than by `NSPopover` |
| `Sources/ImperatorEQ/StatusItemIcon.swift` | The app glyph, shared by the menu bar item and the panel header |
| `Sources/ImperatorEQ/AudioEngine.swift` | Engine state for the panel, permission, device and wake events, and the queue that owns the pipeline |
| `Sources/ImperatorEQ/TapPipeline.swift` | The process tap, private aggregate device, IOProc and `AUNBandEQ` |
| `Sources/ImperatorEQ/SystemAudioAccess.swift` | Reads and requests the system audio recording permission |
| `Sources/ImperatorEQ/CoreAudioDevices.swift` | Property helpers for devices, streams and the default output, and a property listener that can be removed |
| `Sources/ImperatorEQ/EngineCheck.swift` | The `--engine-check` self-check |
| `Sources/ImperatorEQ/EQStore.swift` | UI state and persistence to Application Support |
| `Sources/ImperatorEQ/PopoverContentView.swift` | Panel layout, the update bar, the UPDATES accordion, footer, and the pieces the sections share |
| `Sources/ImperatorEQ/LaunchAtLogin.swift` | The one Open at Login value and the footer's switch |
| `Sources/ImperatorEQ/PressedButtonStyle.swift` | The plain button: no hover, 0.7 only while pressed |
| `Sources/ImperatorEQ/SegmentButton.swift` | The Stereo/Mono choice buttons |
| `Sources/ImperatorEQ/ActionButton.swift` | The grey filled button of the permission notice |
| `Sources/ImperatorEQ/DragGrip.swift` | The grip on a preset you can drag |
| `Sources/ImperatorEQ/EQBandsView.swift` | The band sliders |
| `Sources/ImperatorEQ/KnobView.swift` | The rotary knobs in the CONTROLS section, and the face they share with the slider thumbs |
| `Sources/ImperatorEQ/ToneCheck.swift` | The `--tone-check` self-check for the knobs |
| `Sources/ImperatorEQ/EQSlider.swift` | The slider control |
| `Sources/ImperatorEQ/OutputDeviceView.swift` | Output device picker: one row per output, the chosen one switched on |
| `Sources/ImperatorEQ/PresetManagerView.swift` | Preset list, editing, and reordering with macOS's own drag to reorder |
| `Sources/ImperatorEQ/DropLanding.swift` | Glides a dropped preset into its place: gives the drag image the place's frame, through SwiftUI's private drop view (brandbook 7.18) |
| `Sources/ImperatorEQ/AboutPanel.swift` | About panel |
| `Sources/ImperatorEQ/AboutCheck.swift` | Brandbook gate for the About panel |
| `docs/screenshot.png` | The panel, for this README |
| `Sources/ImperatorEQ/Theme.swift` | `AppColors`, the Imperator palette |
| `Sources/ImperatorEQ/PanelIcons.swift` | The plus, check and reset icons, drawn in code |
| `Sources/ImperatorEQ/UpdateChecker.swift` | The daily check for a newer release on GitHub |
| `imperator.mk` | The release part every Imperator app shares, generated from the brandbook |
| `release-notes.md` | The notes for the next GitHub release |

## Known limits

Nothing lowers the level before the EQ. With the Limiter knob at 0, bands, knobs and Gain
boosted together can clip; turn Limiter up, or Gain down, if loud passages crackle.

Treble and Presence add up above 5 kHz: with both at +10 the top is lifted by about 24 dB, so
turn Limiter up, or Gain down, if bright passages crackle.

The EQ runs on the first two channels. On an output with more, the rest pass through at the
same level without EQ.

Some outputs cannot join an aggregate device, for example another aggregate device. On those
the EQ does not run, the panel says so, and the sound plays as normal.

Headsets, Bluetooth outputs, sleep and wake have not been tested yet.

While the switch is on, the output device keeps running even when nothing plays. That costs
some battery: coreaudiod used about 4% of one core in a measurement with the app idle.

The app is not notarized, so every machine needs **Done** and the `xattr` command from Install
on first launch, and again after each downloaded update.

## Third-party

The app uses Apple frameworks only. Its icons are Apple's SF Symbols, except the menu bar glyph
and the plus, check and reset icons, which are drawn in code.

## License

MIT. See [LICENSE](LICENSE).
