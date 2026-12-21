import SwiftUI

struct PopoverContentView: View {
    @EnvironmentObject var store: EQStore
    @EnvironmentObject var engine: AudioEngine
    let quitAction: () -> Void
    let dismissAction: () -> Void
    @State private var showNewPresetSheet = false

    static let width: CGFloat = 340
    static let offOpacity = 0.3

    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            activateRow
            Divider()
            VStack(spacing: 16) {
                engineNotice
                OutputDeviceView()
                eqSection
                controlsSection
                channelModeSection
                PresetManagerView()
                updatePresetBanner
            }
            // Brandbook 4.1: every band is 16pt at the sides and 12pt above and below.
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            // With the switch off, everything between the header and the footer
            // fades as one, at one level. It all stays usable, so the sound can
            // be set up before the EQ is turned on.
            .opacity(store.isEnabled ? 1 : Self.offOpacity)
            // A line between the last section of the body and the update rows,
            // as there is between every other band of the panel.
            Divider()
            UpdatesAccordion()
            Divider()
            footerView
        }
        .frame(width: PopoverContentView.width)
        // No scroll view and no height cap: the panel is exactly as tall as
        // what is in it, so expanding a section grows the window instead of
        // scrolling inside a fixed box.
        .fixedSize(horizontal: false, vertical: true)
        .background(AppColors.popoverBackground)
        // On the panel rather than on the update bar, which goes away as soon
        // as the new preset is saved and active.
        .sheet(isPresented: $showNewPresetSheet) {
            PresetNameSheet(title: "Save Preset", isTaken: store.presetNameExists) { name in
                store.savePreset(name: name)
                showNewPresetSheet = false
            } onCancel: {
                showNewPresetSheet = false
            }
        }
    }

    /// Drawn once. The header is rebuilt on every state change and the glyph
    /// never varies.
    private static let headerIcon = StatusItemIcon.make(size: 16)

    private var headerView: some View {
        HStack(alignment: .center, spacing: 8) {
            // Brandbook 16.1 keeps the sigil out of the header; this is the
            // app's own icon, the same glyph the menu bar item draws.
            Image(nsImage: PopoverContentView.headerIcon)
                .renderingMode(.template)
                .foregroundStyle(.primary)
                // Brandbook 9.1: placed as drawn. The 16pt image carries 0.5pt of
                // empty margin on each side, measured on 2026-12-20.
                .padding(.horizontal, -0.5)

            Text("Imperator EQ")
                .font(.headline)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    /// The on/off switch, on its own row under the header: ACTIVATE at the left,
    /// the switch at the right edge. It sits outside the body that fades when
    /// it is off, so it reads at full strength either way.
    private var activateRow: some View {
        HStack {
            SectionTitle("ACTIVATE")
            Spacer()
            Toggle("Activate", isOn: $store.isEnabled)
                .brandSwitch(anchor: .trailing)
        }
        // The switch keeps a 24pt layout height; the row is held to 16 (7.2).
        .frame(height: 16)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    /// Shown only when the switch is on but the EQ is not processing, so the
    /// switch never claims something the engine is not doing. Nothing shows
    /// while starting: that takes a fraction of a second.
    ///
    /// Text is `.primary` and `.secondary`, not brand red: red measures 1.73:1
    /// on this panel, below the 4.5:1 caption text needs. The action is a grey
    /// filled button, the unselected look of 7.20.
    @ViewBuilder
    private var engineNotice: some View {
        switch engine.state {
        case .waitingForAccess:
            // The settings button too: the prompt shows once, and access that
            // is reset while the app runs has no prompt on screen.
            notice(title: "Waiting for your permission",
                   body: "Allow Imperator EQ in the macOS prompt, or in Privacy Settings if no prompt "
                       + "is showing. The EQ starts as soon as you do.",
                   opensSettings: true)
        case .accessDenied:
            notice(title: "System audio access is off",
                   body: "Imperator EQ needs it to hear what your Mac plays. It records nothing, "
                       + "and your sound plays as normal until you turn it on.",
                   opensSettings: true)
        case .failed(let deviceName):
            notice(title: "The EQ can\u{2019}t run on \(deviceName)",
                   body: "Your sound plays as normal on it. Choose another output to use the EQ.",
                   opensSettings: false)
        case .off, .starting, .running:
            EmptyView()
        }
    }

    private func notice(title: String, body: String, opensSettings: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if opensSettings {
                ActionButton(title: "Open Privacy Settings") { engine.openAccessSettings() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var eqSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                SectionTitle("EQUALIZER")

                Spacer()

                ResetButton { store.resetBands() }
            }

            EQBandsView(bands: $store.bands)
                .frame(height: 180)
        }
    }

    /// With PRESETS closed, a change to the active preset would go unnoticed, so
    /// three buttons offer what to do with it: Update preset saves into the active
    /// preset, New preset saves the sound as a new one, Reset preset goes back to
    /// what the preset holds. Every kind of change counts:
    /// bands, knobs, balance, stereo/mono, a Reset (`EQStore.differs`). Built-in
    /// presets cannot be updated, so they get no bar.
    @ViewBuilder
    private var updatePresetBanner: some View {
        if !store.presetsExpanded, let preset = store.activePreset, !preset.isDefault, store.differs(from: preset) {
            HStack(spacing: 6) {
                PresetBarButton(title: "Update preset", isPrimary: true, icon: Image(nsImage: PanelIcons.check)) {
                    store.updatePreset(preset)
                }
                .help("Save the current sound into \(preset.name)")
                PresetBarButton(title: "New preset", icon: Image(nsImage: PanelIcons.plus)) {
                    showNewPresetSheet = true
                }
                .help("Save the current sound as a new preset")
                PresetBarButton(title: "Reset preset", icon: Image(nsImage: PanelIcons.reset)) {
                    store.revertToActivePreset()
                }
                .help("Go back to \(preset.name) as saved")
            }
        }
    }

    /// Stereo or mono: the book's choice buttons (7.20), no heading.
    private var channelModeSection: some View {
        SegmentRow {
            SegmentButton(label: "Stereo", selected: !store.isMono) { store.isMono = false }
            SegmentButton(label: "Mono", selected: store.isMono) { store.isMono = true }
        }
    }

    /// Always open: the seven knobs, then the balance slider.
    private var controlsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    SectionTitle("CONTROLS")
                    Spacer()
                    ResetButton { store.resetControls() }
                }
                HStack(spacing: 0) {
                    KnobView(name: "Gain", value: $store.controls.gain, range: -10...10)
                    KnobView(name: "Bass", value: $store.controls.bass, range: -10...10)
                    KnobView(name: "Mid", value: $store.controls.mid, range: -10...10)
                    KnobView(name: "Treble", value: $store.controls.treble, range: -10...10)
                    KnobView(name: "Warmth", value: $store.controls.warmth, range: 0...10)
                    KnobView(name: "Limiter", value: $store.controls.limiter, range: 0...10)
                    KnobView(name: "Presence", value: $store.controls.presence, range: -10...10)
                }
            }
            balanceSection
        }
    }

    /// Balance without a heading or a readout: the slider with L and R at its ends.
    private var balanceSection: some View {
        HStack(spacing: 8) {
            Text("L")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 16)

            EQSlider(value: $store.balance, range: -1...1, snapToCenter: true)

            Text("R")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 16)
        }
    }

    /// Brandbook 9.2: Open at Login at the left, the actions at the right.
    private var footerView: some View {
        HStack {
            LaunchAtLoginToggle()

            Spacer()

            // The panel sits at the pop-up menu level, above ordinary windows,
            // so it closes first or the About panel would open behind it.
            Button {
                dismissAction()
                AboutPanel.show()
            } label: {
                Text("About")
                    .font(.caption)
            }
            .buttonStyle(PressedButtonStyle())
            .help("About Imperator EQ")

            Button(action: quitAction) {
                Text("Quit")
                    .font(.caption)
            }
            .buttonStyle(PressedButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

/// The update checker's two rows behind an UPDATES accordion, the last band of the
/// panel above the footer divider (brandbook 7.4: a menu bar app with no settings
/// window). Collapsed, since the version number and the daily-check switch are not
/// what the panel was opened for; it opens itself the first time an update appears,
/// because this is where the update shows for a user who has denied notifications.
///
/// No animation, on purpose: the panel resizes its window at once, so an animated
/// reveal would leave it standing open around an empty gap.
struct UpdatesAccordion: View {
    @AppStorage(UpdateChecker.enabledKey) private var checkForUpdates = true
    @State private var isExpanded = false
    @State private var autoExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: { isExpanded.toggle() }) {
                HStack {
                    // Stays .secondary whatever the status. Brandbook 7.4: #A01818
                    // measures 1.04:1 on this material against the 4.5:1 WCAG AA asks
                    // of small text, so red reads worse than the grey it replaces.
                    // The accordion opening itself carries the news.
                    Text("UPDATES")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.secondary)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, isExpanded ? 0 : 12)
            .accessibilityLabel("Updates")
            .accessibilityValue(isExpanded ? "expanded" : "collapsed")

            if isExpanded {
                updateRows
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
            }
        }
        .transaction { $0.animation = nil }
        .onAppear(perform: expandOnce)
        .onChange(of: UpdateChecker.shared.status) { _, _ in expandOnce() }
    }

    /// Opens the accordion the first time an update is waiting, once per launch,
    /// so someone who closes it again is not fought on every status change.
    private func expandOnce() {
        guard UpdateChecker.shared.available != nil, !autoExpanded else { return }
        autoExpanded = true
        isExpanded = true
    }

    /// The switch on one row; the last result, Download when there is a newer
    /// release, and Check Now, which runs even with the switch off because it is
    /// asked for, on the next. Installing stays manual: Download opens the page.
    private var updateRows: some View {
        VStack(spacing: 6) {
            HStack {
                Text("Check for updates")
                    .font(.caption)
                Spacer()
                Toggle("Check for updates", isOn: $checkForUpdates)
                    .brandSwitch(anchor: .trailing)
                    .onChange(of: checkForUpdates) { _, on in
                        if on { UpdateChecker.shared.checkIfDue() }
                    }
            }
            // The switch keeps a 24pt layout height; the row is held to 16 (7.2).
            .frame(height: 16)

            HStack(spacing: 8) {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(UpdateChecker.shared.available == nil ? Color.secondary : Color.primary)
                    .lineLimit(1)
                Spacer()
                if let update = UpdateChecker.shared.available {
                    Button(action: { UpdateChecker.open(update.page) }) {
                        Text("Download").font(.caption)
                    }
                    .buttonStyle(PressedButtonStyle())
                }
                Button(action: { Task { await UpdateChecker.shared.check() } }) {
                    Text("Check Now").font(.caption)
                }
                .buttonStyle(PressedButtonStyle())
                .disabled(UpdateChecker.shared.status == .checking)
            }
        }
    }

    /// The last result. A 340 pt row does not name both versions, so no "you have".
    private var status: String {
        let current = UpdateChecker.currentVersion
        switch UpdateChecker.shared.status {
        case .idle: return "Version \(current)"
        case .checking: return "Checking\u{2026}"
        case .upToDate: return "Up to date, version \(current)"
        case .failed: return "Could not reach GitHub"
        case .available(let release): return "Version \(release.version) is available"
        }
    }
}

// MARK: - Shared pieces of the panel

/// One of the three equal buttons of the update bar. A filled button of the book
/// (3.2, 7.1): 12pt semibold, brand red with white text for Update preset, the grey
/// of an unselected 7.20 choice for the others. No hover; the grey darkens only
/// while it is pressed. An icon sits before the title.
struct PresetBarButton: View {
    let title: String
    var isPrimary = false
    let icon: Image
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                icon
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 10, height: 10)
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .font(.system(size: 12, weight: .semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(BarFillStyle(isPrimary: isPrimary))
    }
}

private struct BarFillStyle: ButtonStyle {
    let isPrimary: Bool

    func makeBody(configuration: Configuration) -> some View {
        let fill: Color = isPrimary
            ? AppColors.brand
            : Color.white.opacity(configuration.isPressed ? 0.20 : 0.10)
        configuration.label
            .foregroundStyle(isPrimary ? Color.white : Color.primary)
            .opacity(isPrimary && configuration.isPressed ? 0.7 : 1.0)
            .background { RoundedRectangle(cornerRadius: 6, style: .continuous).fill(fill) }
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

/// The Reset at the right of a section title: EQUALIZER and CONTROLS.
struct ResetButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(nsImage: PanelIcons.reset)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 10, height: 10)
                Text("Reset")
                    .font(.caption)
            }
        }
        .buttonStyle(PressedButtonStyle())
    }
}

/// The small title each section of the panel starts with.
struct SectionTitle: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
    }
}

/// A section title that opens and closes the rows under it.
struct CollapsibleHeader: View {
    let title: String
    /// Shown after the title on the same row, regular where the title is bold,
    /// behind a brand red dot: PRESETS names the active preset.
    var detail: String?
    @Binding var isExpanded: Bool

    var body: some View {
        Button(action: { isExpanded.toggle() }) {
            HStack(spacing: 8) {
                SectionTitle(title)
                if let detail {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(AppColors.brand)
                            .frame(width: 8, height: 8)
                        Text(detail)
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isExpanded ? 90 : 0))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The radio mark of a preset row (brandbook 7.5): a ring with a brand red dot in it
/// when active, an empty `.secondary` ring otherwise, 13pt like the name beside it.
struct ActiveDot: View {
    let isActive: Bool

    var body: some View {
        Image(systemName: isActive ? "largecircle.fill.circle" : "circle")
            .font(.system(size: 13))
            .foregroundStyle(isActive ? AppColors.brand : Color.secondary)
            // One fixed box for both symbols, 15pt at 13pt, measured on
            // 2026-12-20, so the name beside it never moves.
            .frame(width: 15, height: 15)
    }
}

extension View {
    /// Brandbook 7.2's switch: the system switch scaled to 0.55, brand tint, no
    /// label, and no frame, since a frame would only add invisible padding.
    ///
    /// Scaling leaves the layout frame at full size, 54 pt wide, so a switch
    /// scaled from its centre sits 12 pt inside whatever it is aligned to. At the
    /// right end of a row, `anchor: .trailing` puts its drawn edge on the row's.
    func brandSwitch(anchor: UnitPoint = .center, tint: Color = AppColors.brand) -> some View {
        toggleStyle(.switch)
            .scaleEffect(0.55, anchor: anchor)
            .tint(tint)
            .labelsHidden()
    }

    /// A row in the output or preset list: its padding and a click anywhere on it.
    /// No hover state: rows stay flat under the pointer (brandbook 7.5).
    func listRow(onTap: @escaping () -> Void) -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
    }
}
