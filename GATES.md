# Imperator EQ: brandbook pass gates (2026-12-20)

The book's rules up to D-86, applied to Imperator EQ. Each runnable gate prints a token on
success; the manual ones are Goran's.

- [x] G1: the brandbook check passes with no failing rule
  CHECK: python3 ../imperator-apps-brandbook/tools/check.py --path . | tail -1
  EXPECT: result: 0 failing
  EVIDENCE: automatic-evidence=v1; definition-sha256=6ca41bdf6bd45f53573c342e928189540ab0e4a3524831d3a25e27bff453e495; exit=0; EXPECT=matched; output-sha256=08b27b7a2ed726096efbb323f9915e72057f4f063212e53a12b0beb2305096fc; output-bytes=50; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G2: the release build has no warnings, requires macOS 27.3 and is stamped with the installed SDK
  CHECK: make build 2>&1 | grep -c "warning:" | grep -qx 0 && otool -l "build/Imperator EQ.app/Contents/MacOS/ImperatorEQ" | grep -A4 LC_BUILD_VERSION | tr -s ' ' | grep -q "minos 27.3" && echo BUILD_CLEAN
  EXPECT: BUILD_CLEAN
  EVIDENCE: automatic-evidence=v1; definition-sha256=4d823f96abefad44bd1e7928df1ab344eddc779eb2ead04047fc1420c641a403; exit=0; EXPECT=matched; output-sha256=307437b97cfdcaf6804e28720e47308750ef34a87d5a60b11d224a82d7d0aa58; output-bytes=12; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G3: no hover state anywhere: no hover modifier, no hover button, no hover underline
  CHECK: ! grep -rnE "onHover|isHovered|HoverButton|hoverDimmed|HoverDimmed|isLinkHovered" Sources && echo NO_HOVER
  EXPECT: NO_HOVER
  EVIDENCE: automatic-evidence=v1; definition-sha256=c464e7231c025a62d9a4d9fb89b21cb3f4dde2c600696061dcd26d69aa773c84; exit=0; EXPECT=matched; output-sha256=f12ce4ba18e7a30144af2d7d302b14b79c1af5e49853c0c78d84a2353e41f575; output-bytes=9; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G4: every plain button uses the book's PressedButtonStyle, defined once
  CHECK: test "$(grep -rl "struct PressedButtonStyle" Sources | wc -l | tr -d ' ')" = 1 && grep -rq "buttonStyle(PressedButtonStyle())" Sources && echo PRESSED_OK
  EXPECT: PRESSED_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=1571455347f0460cad214097769e274c0addd0f670ecfb0e277c045cef55bf7b; exit=0; EXPECT=matched; output-sha256=f9b24acb8ab614bdda4e4807561c85573a1976edb2a63f71d03824979ec74a76; output-bytes=11; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G5: one shared Open at Login value, read only in LaunchAtLogin, refreshed before the panel shows
  CHECK: grep -rq "final class LaunchAtLogin" Sources && test "$(grep -rl "SMAppService.mainApp" Sources | wc -l | tr -d ' ')" = 1 && grep -q "LaunchAtLogin.shared.refresh()" Sources/ImperatorEQ/AppDelegate.swift && echo LOGIN_SHARED
  EXPECT: LOGIN_SHARED
  EVIDENCE: automatic-evidence=v1; definition-sha256=9448d2b01ef659fc285d9358042ae3eaca71afa98384765cc4055fd36ddcff51; exit=0; EXPECT=matched; output-sha256=85b21d9f4e3d3ae723c5a83fa758623089e9ce71bd7090374559187a50c2f793; output-bytes=13; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G6: the panel opens active and key, and sits on the menu bar's bottom edge (6.1)
  CHECK: grep -A4 "panel.show(from: button)" Sources/ImperatorEQ/AppDelegate.swift | grep -q "NSApp.activate(ignoringOtherApps: true)" && grep -A5 "panel.show(from: button)" Sources/ImperatorEQ/AppDelegate.swift | grep -q "panel.makeKey()" && grep -q "y: buttonWindow.frame.minY" Sources/ImperatorEQ/MenuBarPanel.swift && grep -q "isolated deinit" Sources/ImperatorEQ/MenuBarPanel.swift && grep -q "localClickMonitor" Sources/ImperatorEQ/MenuBarPanel.swift && echo PANEL_OK
  EXPECT: PANEL_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=dd900df13c0efbe56d9108ac6d82e6202e5a17710edd708cb5630bf2317ed868; exit=0; EXPECT=matched; output-sha256=849697666ec42d8342deb835fc3831f9e7877d4abd40268a7c6d969992988754; output-bytes=9; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G7: your own presets reorder with Apple's drag to reorder, the built-in ones stay put
  CHECK: grep -q ".reorderable()" Sources/ImperatorEQ/PresetManagerView.swift && grep -q ".reorderContainer(for: EQPreset.self" Sources/ImperatorEQ/PresetManagerView.swift && ! grep -q "DragGesture(" Sources/ImperatorEQ/PresetManagerView.swift && echo REORDER_NATIVE
  EXPECT: REORDER_NATIVE
  EVIDENCE: automatic-evidence=v1; definition-sha256=cdafbf563ea7a908e33e4162604f0992f40de87ff370543e98b9e9d2ce7d1c2f; exit=0; EXPECT=matched; output-sha256=0245d96efc3eff52039c80a7b53130ed147672c6d164970e2ebb627fc9ed83c4; output-bytes=15; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G8: Stereo and Mono are the book's segmented choice buttons (7.20)
  CHECK: grep -q "SegmentRow" Sources/ImperatorEQ/PopoverContentView.swift && grep -q "struct SegmentButton" -r Sources && echo SEGMENTS_OK
  EXPECT: SEGMENTS_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=c529a075c39c7e1d6b1c7bd364b92ce9047b51b50dc7ed462566d751d24483e0; exit=0; EXPECT=matched; output-sha256=ddee20e0149d4ed9a6d4b0e914e3689921fe1e4bf0c3f2c9b3a8f6f082e6553e; output-bytes=12; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G9: the update rows live only in the UPDATES accordion, and every band is 16 by 12 (4.1)
  CHECK: ! grep -rq "AppUpdateRow" Sources && ! grep -rnE "padding\(\.vertical, 10\)|padding\(\.top, 12\.5\)|padding\(\.bottom, 13\)" Sources/ImperatorEQ/PopoverContentView.swift && echo BANDS_OK
  EXPECT: BANDS_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=8a083a20fc85d1d98c9acd8dab842221e255c67e7346cd7b3c2b8db2503d67db; exit=0; EXPECT=matched; output-sha256=39c1ea7a2bc199b732ee60452e7ef3f5503d9678d740de47c71918fd5db49aee; output-bytes=9; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G10: the reset icon is redrawn so its arrowhead never touches the circle: 315 degrees of circle, a tail along its tangent, a right-angle arrowhead flanking the tail (Goran, 2026-12-20)
  EVIDENCE: 2026-12-20, rendered at 240px and at the panel's 10pt beside the old icon: the circle runs from 9 o'clock counter-clockwise to half past ten, the tail continues along its tangent, and the arrowhead's arms (up and right, 90 degrees apart) flank the tail with clear space to the circle at both ends. Goran's look at the panel is G17.

- [x] G11: the sound is unchanged: the tone and engine checks pass
  CHECK: "build/Imperator EQ.app/Contents/MacOS/ImperatorEQ" --tone-check 2>&1 | tail -1
  EXPECT: TONE_CHECK_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=c39519f9be2a6ffb91bb76a814d0d098b789503ded88ee7ffa853efaf164c700; exit=0; EXPECT=matched; output-sha256=8edd2730ca1d139dd4c1ca32cb7bbe1adbe12fdda75ec0eeb246dfdb79804d70; output-bytes=14; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G12: the About panel passes its own check
  CHECK: "build/Imperator EQ.app/Contents/MacOS/ImperatorEQ" --about-check 2>&1 | tail -1
  EXPECT: ABOUT_PANEL_OK
  EVIDENCE: automatic-evidence=v1; definition-sha256=2888ccd78e7131bf1525bf7d1c21b434318b55062994dfd368a758b12ed05097; exit=0; EXPECT=matched; output-sha256=fcd7f0451c7dd210e2caa02ba63e34c3b8ce464858800533758bb54fe83c4462; output-bytes=15; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G13: the shared release part is included, as in every other app
  CHECK: grep -q "^include imperator.mk" Makefile && test -f imperator.mk && make -n release VERSION=9.9.9.9 >/dev/null 2>&1 && echo RELEASE_SHARED
  EXPECT: RELEASE_SHARED
  EVIDENCE: automatic-evidence=v1; definition-sha256=52b3515ea4b002488ae8b41a5e56e4da45d12a8c5c9972d0c9e48e7e86152c40; exit=0; EXPECT=matched; output-sha256=62077fc031644e6b3cf4249d9fa70fa67023d4420356987d32e97db197226c7d; output-bytes=15; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G14: Periphery finds no unused code beyond the kept exceptions (manual review of the scan)
  EVIDENCE: 2026-12-20, Periphery 3.8.0 on a debug build with tests and on a release index, with Codable, Equatable, @objc and protocol parameters retained: 0 findings in both. The one finding before, DragGrip.height, was left unused by the new preset rows and is removed.

- [x] G15: the header glyph is placed as drawn: its measured margin is pulled out (9.1)
  EVIDENCE: 2026-12-20, StatusItemIcon.make(size: 16) rendered at 2x: ink in columns 1 to 30 of 32, so 0.5pt of empty margin on each side; the header pulls it out with .padding(.horizontal, -0.5), as Imperator DefaultBrowser and Island do.

- [x] G16: README and CLAUDE.md describe the panel as it now is (manual review)
  EVIDENCE: 2026-12-20: README states macOS 27.3, the presets' native drag, the knob value while turning, the panel's corner and top edge from the book, make release from imperator.mk, and the new files in Layout; CLAUDE.md the Makefile build, the 27.3 stamp, the book's panel class and activation, no hover, and every new file. build.sh is gone from both, with the file.

- [x] G17: Goran has looked at the installed panel and approved it
  EVIDENCE: Goran, 2026-12-20, on the installed build: approved the panel and kept the switches on the output rows (his words, translated: "yes, keep the switches"). On the slider thumbs with the knobs' face, the same day: "much better" (translated).

- [x] G18: your own presets come first in PRESETS and the built-in ones below them (Goran, 2026-12-20)
  CHECK: python3 -c "t=open('Sources/ImperatorEQ/PresetManagerView.swift').read(); i=t.find('ForEach(own)'); j=t.find('ForEach(builtIn)'); print('OWN_FIRST' if 0 <= i < j else 'WRONG_ORDER')"
  EXPECT: OWN_FIRST
  EVIDENCE: automatic-evidence=v1; definition-sha256=8ec1c91dbede64b3efd315519d8592bdcbf406a639400f2c5dfcc674bcdd192e; exit=0; EXPECT=matched; output-sha256=0002789921e0f099cfa74ec61ec1392774adc5c13d831232b80ed20e2beda6b6; output-bytes=10; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G19: the trash on your own presets is in the text colour, never red (brandbook 7.5; Goran, 2026-12-20, after a trial in brand red)
  CHECK: python3 -c "t=open('Sources/ImperatorEQ/PresetManagerView.swift').read(); i=t.find('Image(systemName: \"trash\")'); w=t[i:t.find('}', i)]; print('TRASH_TEXT_COLOUR' if i >= 0 and 'AppColors.brand' not in w and '.red' not in w and 'Color(red' not in w else 'TRASH_RED')"
  EXPECT: TRASH_TEXT_COLOUR
  EVIDENCE: automatic-evidence=v1; definition-sha256=5627fb2b39ad00bae5c48b74f0d54d728b7b5b08216b85f376ae9d6b763aec17; exit=0; EXPECT=matched; output-sha256=4a7ccae3c22e4d5f187c61e21450c90260ac6da2e85e5e4149048fcac68ce25b; output-bytes=18; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries

- [x] G20: the thumbs of the band and balance sliders have the knobs' face, `ControlFace` (Goran, 2026-12-20)
  CHECK: grep -q "ControlFace.gradient" Sources/ImperatorEQ/EQBandsView.swift && grep -q "ControlFace.gradient" Sources/ImperatorEQ/EQSlider.swift && grep -q "linearGradient(ControlFace.gradient" Sources/ImperatorEQ/KnobView.swift && ! grep -q "fill(Color.secondary)" Sources/ImperatorEQ/EQBandsView.swift Sources/ImperatorEQ/EQSlider.swift && echo THUMBS_SHARE_FACE
  EXPECT: THUMBS_SHARE_FACE
  EVIDENCE: automatic-evidence=v1; definition-sha256=038a9a7bb0d957a4bb4b7cb51a2458160b48c4d74ae40036d50b565f457c2770; exit=0; EXPECT=matched; output-sha256=7d05b2bbb5f1238c0c1448d4ec9649bff8e0dac9d1401129e79c71bc1db2c54b; output-bytes=18; shell=/bin/sh; cwd=/Users/goran/Code/imperator/imperator-eq; path=693a388e39bb/33 entries
