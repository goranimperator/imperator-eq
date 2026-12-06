import SwiftUI
import ServiceManagement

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
            .padding(16)
            // With the switch off, everything between the header and the footer
            // fades as one, at one level. It all stays usable, so the sound can
            // be set up before the EQ is turned on.
            .opacity(store.isEnabled ? 1 : Self.offOpacity)
            // A line between the last section of the body and the update rows,
            // as there is between every other band of the panel.
            Divider()
            AppUpdateRow()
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
            Toggle("", isOn: $store.isEnabled)
                .brandSwitch(anchor: .trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    /// Shown only when the switch is on but the EQ is not processing, so the
    /// switch never claims something the engine is not doing. Nothing shows
    /// while starting: that takes a fraction of a second.
    ///
    /// Text is `.primary` and `.secondary`, not brand red: red measures 1.73:1
    /// on this panel, below the 4.5:1 caption text needs. The action is a
    /// system bordered button, the brandbook 7.11 action, because a resting
    /// HoverButton measures 3.35:1.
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
                Button("Open Privacy Settings") { engine.openAccessSettings() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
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
            HStack(spacing: 8) {
                PanelButton(title: "Update preset", isSelected: true, isToggle: false, icon: LucideIcons.check) {
                    store.updatePreset(preset)
                }
                .help("Save the current sound into \(preset.name)")
                PanelButton(title: "New preset", isSelected: false, isToggle: false, icon: LucideIcons.plus) {
                    showNewPresetSheet = true
                }
                .help("Save the current sound as a new preset")
                PanelButton(title: "Reset preset", isSelected: false, isToggle: false, icon: LucideIcons.rotateCCW) {
                    store.revertToActivePreset()
                }
                .help("Go back to \(preset.name) as saved")
            }
        }
    }

    /// Stereo or mono, two half-width buttons and no heading.
    private var channelModeSection: some View {
        HStack(spacing: 8) {
            PanelButton(title: "Stereo", isSelected: !store.isMono) { store.isMono = false }
            PanelButton(title: "Mono", isSelected: store.isMono) { store.isMono = true }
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

    private var footerView: some View {
        HStack(spacing: 12) {
            LaunchAtLoginToggle()

            Spacer()

            // The panel sits at the pop-up menu level, above ordinary windows,
            // so it closes first or the About panel would open behind it.
            HoverButton {
                dismissAction()
                AboutPanel.show()
            } label: {
                Text("About")
                    .font(.caption)
            }
            .help("About Imperator EQ")

            HoverButton(action: quitAction) {
                Text("Quit")
                    .font(.caption)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

/// A newer release of the app itself, from `UpdateChecker`; not the preset
/// update bar. It sits outside the body that fades with the switch off, so it
/// reads at full strength either way, and opens the release page: installing
/// stays manual.
struct AppUpdateRow: View {
    var body: some View {
        if let update = UpdateChecker.shared.available {
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.down.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(AppColors.brand)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Version \(update.version) is out")
                            .font(.system(size: 12, weight: .medium))
                        Text("You have \(UpdateChecker.currentVersion)")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Download") { UpdateChecker.open(update.page) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                Divider()
            }
        }
    }
}

/// The update checker's two rows behind an UPDATES accordion, the last band of the
/// panel above the footer divider (brandbook 7.4: a menu bar app with no settings
/// window). Collapsed, since the version number and the daily-check switch are not
/// what the panel was opened for; it opens itself the first time an update appears,
/// because this is where the row shows for a user who has denied notifications.
///
/// No animation, on purpose: the panel resizes its window at once, so an animated
/// reveal would leave it standing open around an empty gap.
struct UpdatesAccordion: View {
    @AppStorage(UpdateChecker.enabledKey) private var checkForUpdates = true
    @State private var isExpanded = false
    @State private var autoExpanded = false

    private var updateWaiting: Bool { UpdateChecker.shared.available != nil }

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
            .padding(.top, 12.5)
            .padding(.bottom, isExpanded ? 0 : 12.5)

            if isExpanded {
                updateRows
                    .padding(.top, 12)
                    .padding(.bottom, 13)
            }
        }
        .transaction { $0.animation = nil }
        .onAppear(perform: expandOnce)
        .onChange(of: UpdateChecker.shared.status) { _, _ in expandOnce() }
    }

    /// Opens the accordion the first time an update is waiting, once per launch,
    /// so someone who closes it again is not fought on every status change.
    private func expandOnce() {
        guard updateWaiting, !autoExpanded else { return }
        autoExpanded = true
        isExpanded = true
    }

    /// The switch on one row; the last result and Check Now, which runs even with
    /// the switch off because it is asked for, on the next.
    private var updateRows: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                Text("Check for updates")
                    .font(.caption)
                Spacer()
                Toggle("", isOn: $checkForUpdates)
                    .brandSwitch(anchor: .trailing)
                    .onChange(of: checkForUpdates) { _, on in
                        if on { UpdateChecker.shared.checkIfDue() }
                    }
            }
            HStack(spacing: 8) {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(updateWaiting ? AnyShapeStyle(AppColors.brand) : AnyShapeStyle(.secondary))
                    .lineLimit(1)
                Spacer()
                if let update = UpdateChecker.shared.available {
                    HoverButton(action: { UpdateChecker.open(update.page) }) {
                        Text("Download").font(.caption)
                    }
                }
                HoverButton(action: { Task { await UpdateChecker.shared.check() } }) {
                    Text("Check Now").font(.caption)
                }
                .disabled(UpdateChecker.shared.status == .checking)
            }
        }
        .padding(.horizontal, 16)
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

struct LaunchAtLoginToggle: View {
    @State private var isEnabled = LaunchAtLoginToggle.isRegistered

    /// On, or on and waiting for the user to approve it in Login Items: either way
    /// the app is registered, and turning the switch off has to unregister it.
    private static var isRegistered: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    var body: some View {
        HStack(spacing: 6) {
            Text("Open at Login")
                .font(.caption)
                .foregroundStyle(.primary)
            Toggle("", isOn: $isEnabled)
                .brandSwitch()
                .onChange(of: isEnabled) { _, newValue in
                    // A change made here, not one read back from the system below.
                    guard newValue != Self.isRegistered else { return }
                    do {
                        if newValue {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        isEnabled = Self.isRegistered
                    }
                }
        }
        .hoverDimmed()
        // Login Items can change in System Settings while the app runs, and the
        // panel is built once: read the state again each time it comes up.
        .onAppear(perform: refresh)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in refresh() }
    }

    private func refresh() {
        let current = Self.isRegistered
        if isEnabled != current { isEnabled = current }
    }
}

struct HoverButton<Label: View>: View {
    let action: () -> Void
    @ViewBuilder let label: () -> Label

    var body: some View {
        Button(action: action) {
            label()
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
        .hoverDimmed()
    }
}

// MARK: - Shared pieces of the panel

/// A full-width button of the panel: the Stereo/Mono halves and the three parts
/// of the update bar. Selected is filled brand red with white text (7.96:1 on
/// #A01818); otherwise a faint fill with secondary text. The update bar's buttons
/// are no toggles (`isToggle` false), so VoiceOver hears no "selected".
struct PanelButton: View {
    let title: String
    let isSelected: Bool
    var isToggle = true
    /// A `LucideIcons` icon before the title.
    var icon: NSImage?
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            // 3 pt to the icon: at 4, Update preset in semibold needs 85.6 pt and a
            // third of the update bar leaves 85.3 inside the padding.
            HStack(spacing: 3) {
                if let icon { PanelIcon(icon) }
                Text(title)
                    .lineLimit(1)
            }
            .font(.caption.weight(isSelected ? .semibold : .regular))
            .foregroundStyle(isSelected ? AnyShapeStyle(Color.white) : AnyShapeStyle(.secondary))
            // Buttons in a row share it equally; 6 pt on every side is the least
            // each keeps around its content.
            .padding(6)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isSelected ? AppColors.brand
                          : Color.white.opacity(isHovered ? 0.1 : 0.06))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .accessibilityAddTraits(isToggle && isSelected ? .isSelected : [])
    }
}

/// The Reset at the right of a section title: EQUALIZER and CONTROLS.
struct ResetButton: View {
    let action: () -> Void

    var body: some View {
        HoverButton(action: action) {
            HStack(spacing: 4) {
                PanelIcon(LucideIcons.rotateCCW)
                Text("Reset")
                    .font(.caption)
            }
        }
    }
}

/// A `LucideIcons` icon beside caption text, in the text's colour.
struct PanelIcon: View {
    let image: NSImage

    init(_ image: NSImage) { self.image = image }

    var body: some View {
        Image(nsImage: image)
            .renderingMode(.template)
            .resizable()
            .frame(width: 10, height: 10)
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

/// The radio mark of an output or preset row, the same as the radio buttons in
/// the other Imperator apps (FinderTerminal): a ring with a brand red dot in it
/// when active, an empty `.secondary` ring otherwise.
struct ActiveDot: View {
    let isActive: Bool

    var body: some View {
        Image(systemName: isActive ? "largecircle.fill.circle" : "circle")
            .font(.system(size: 11))
            .foregroundStyle(isActive ? AppColors.brand : Color.secondary)
    }
}

/// Full opacity under the pointer, 45% at rest.
private struct HoverDimmed: ViewModifier {
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .opacity(isHovered ? 1.0 : 0.45)
            .animation(.easeInOut(duration: 0.2), value: isHovered)
            .onHover { isHovered = $0 }
    }
}

extension View {
    /// Brandbook 7.2's switch: the system switch scaled to 0.55, brand tint, no
    /// label, and no frame, since a frame would only add invisible padding.
    ///
    /// Scaling leaves the layout frame at full size, 54 pt wide, so a switch
    /// scaled from its centre sits 12 pt inside whatever it is aligned to. At the
    /// right end of a row, `anchor: .trailing` puts its drawn edge on the row's.
    func brandSwitch(anchor: UnitPoint = .center) -> some View {
        toggleStyle(.switch)
            .scaleEffect(0.55, anchor: anchor)
            .tint(AppColors.brand)
            .labelsHidden()
    }

    func hoverDimmed() -> some View {
        modifier(HoverDimmed())
    }

    /// A row in the output or preset list: its padding, the brand wash under
    /// the pointer, and a tap anywhere on it.
    func listRow(isHovered: Binding<Bool>, onTap: @escaping () -> Void) -> some View {
        padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isHovered.wrappedValue ? AppColors.brand.opacity(0.1) : Color.clear)
            )
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
            .onHover { isHovered.wrappedValue = $0 }
    }
}
