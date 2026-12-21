import SwiftUI

/// The PRESETS section: your own presets at the top (Goran, 2026-12-20), then the
/// built-in ones. You reorder your own by dragging them with Apple's own drag to reorder
/// (brandbook 7.18): `.reorderable()` on your presets and `.reorderContainer(for:)` on the
/// stack, so the row you grab lifts, the others slide out of its way, and SwiftUI hands
/// over the move once, on the drop. The built-in presets are not reorderable and stay
/// below yours.
struct PresetManagerView: View {
    @EnvironmentObject var store: EQStore

    @State private var showSaveSheet = false
    @State private var editingPreset: EQPreset?
    /// Height of one row, measured off a rendered one, for the list's height cap.
    @State private var rowHeight: CGFloat = 28
    /// Where each of your presets sits, so a dropped row glides into its place (`DropLanding`).
    @State private var rowFrames = RowFrames<EQPreset.ID>()

    private static let rowSpacing: CGFloat = 4
    private static let visibleRows = 5
    /// Brandbook 7.18, the house settle, for the VoiceOver moves.
    private static let settle = Animation.spring(response: 0.32, dampingFraction: 0.8)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CollapsibleHeader(title: "PRESETS", detail: store.activePreset?.name, isExpanded: $store.presetsExpanded)

            if store.presetsExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Spacer()
                        Button(action: { showSaveSheet = true }) {
                            HStack(spacing: 4) {
                                Image(nsImage: PanelIcons.plus)
                                    .renderingMode(.template)
                                    .resizable()
                                    .frame(width: 10, height: 10)
                                Text("Save current as new preset")
                            }
                            .font(.caption)
                        }
                        .buttonStyle(PressedButtonStyle())
                    }

                    // Never empty: the built-in presets cannot be deleted. Five rows
                    // tall at most, past that the list scrolls; your own come first, so
                    // they are the rows in view.
                    ScrollView(.vertical) {
                        VStack(spacing: Self.rowSpacing) {
                            ForEach(own) { preset in
                                row(preset)
                                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { rowFrames.byID[preset.id] = $0 }
                                    .accessibilityAction(named: "Move Up") { move(preset, by: -1) }
                                    .accessibilityAction(named: "Move Down") { move(preset, by: 1) }
                            }
                            .reorderable()
                            ForEach(builtIn) { preset in
                                row(preset)
                            }
                        }
                        .reorderContainer(for: EQPreset.self, isEnabled: own.count > 1) { difference in
                            var next = own
                            difference.apply(to: &next)
                            // Also for a drop back into its own place: the row glides there.
                            DropLanding.target = rowFrames.landing(of: difference.sources.first, in: next.map(\.id),
                                                                   oldOrder: own.map(\.id))
                            guard next.map(\.id) != own.map(\.id) else { return }
                            store.reorderUserPresets(to: next.map(\.id))
                        }
                        .onDropSessionUpdated { session in
                            switch session.phase {
                            case .entering: DropLanding.prepare(); rowFrames.dragEntered()
                            case .ended, .dataTransferCompleted: DropLanding.target = nil
                            default: break
                            }
                        }
                    }
                    // A scroll during a drag moves every place a row can land in (book 7.18).
                    .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
                        rowFrames.scrollOffset = y
                    }
                    .frame(height: min(listHeight, maxListHeight))
                    // Brandbook 7.5: the list reaches 8pt back out of the band, so each
                    // row's own 8pt of padding puts its content on the 16pt edge.
                    .padding(.horizontal, -8)
                }
                .padding(.top, 6)
            }
        }
        .sheet(isPresented: $showSaveSheet) {
            PresetNameSheet(title: "Save Preset", isTaken: store.presetNameExists) { name in
                store.savePreset(name: name)
                showSaveSheet = false
            } onCancel: {
                showSaveSheet = false
            }
        }
        .sheet(item: $editingPreset) { preset in
            // Keeping its own name, in another case, is not a clash.
            PresetNameSheet(title: "Rename Preset", name: preset.name,
                            isTaken: { $0.lowercased() != preset.name.lowercased() && store.presetNameExists($0) }) { name in
                store.renamePreset(preset, to: name)
                editingPreset = nil
            } onCancel: {
                editingPreset = nil
            }
        }
    }

    private var builtIn: [EQPreset] { store.presets.filter(\.isDefault) }
    private var own: [EQPreset] { store.presets.filter { !$0.isDefault } }

    private func row(_ preset: EQPreset) -> some View {
        PresetRowView(
            preset: preset,
            isActive: store.activePresetId == preset.id,
            isModified: store.activePresetId == preset.id && !preset.isDefault && store.differs(from: preset),
            isReorderable: !preset.isDefault,
            onApply: { store.applyPreset(preset) },
            onUpdate: { store.updatePreset(preset) },
            onDelete: { store.deletePreset(preset) },
            onRename: { editingPreset = preset }
        )
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            if height > 0 && abs(height - rowHeight) > 0.5 { rowHeight = height }
        }
    }

    private var listHeight: CGFloat {
        max(CGFloat(store.presets.count) * (rowHeight + Self.rowSpacing) - Self.rowSpacing, 0)
    }

    /// The most rows the list shows without scrolling: as many as the built-in
    /// presets, so a fresh install scrolls nothing, and with presets of your own the
    /// built-in ones are what scrolls out of view below them.
    private var maxListHeight: CGFloat {
        CGFloat(Self.visibleRows) * (rowHeight + Self.rowSpacing) - Self.rowSpacing
    }

    /// The keyboard and VoiceOver path: a row only a pointer can move is half a control.
    private func move(_ preset: EQPreset, by step: Int) {
        var ids = own.map(\.id)
        guard let from = ids.firstIndex(of: preset.id) else { return }
        let to = min(max(from + step, 0), ids.count - 1)
        guard to != from else { return }
        ids.remove(at: from)
        ids.insert(preset.id, at: to)
        withAnimation(Self.settle) { _ = store.reorderUserPresets(to: ids) }
    }
}

/// Asks for a preset name, for both saving and renaming.
struct PresetNameSheet: View {
    let title: String
    let isTaken: (String) -> Bool
    let onSave: (String) -> Void
    let onCancel: () -> Void
    @State private var name: String

    init(title: String, name: String = "", isTaken: @escaping (String) -> Bool,
         onSave: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.title = title
        self.isTaken = isTaken
        self.onSave = onSave
        self.onCancel = onCancel
        _name = State(initialValue: name)
    }

    /// What would be saved: no spaces at either end, so a blank name is empty and
    /// "Rock " is the same preset as "Rock".
    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var nameIsDuplicate: Bool {
        !trimmed.isEmpty && isTaken(trimmed)
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.headline)

            VStack(alignment: .leading, spacing: 4) {
                TextField("Preset name", text: $name)
                    .textFieldStyle(.bordered)
                    .textInputBorderShape(.roundedRectangle)
                    .frame(width: 200)

                if nameIsDuplicate {
                    Text("A preset with this name already exists. Please choose a different name.")
                        .font(.caption)
                        .foregroundStyle(.red)
                        .frame(width: 200, alignment: .leading)
                }
            }

            HStack {
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button("Save") {
                    guard !trimmed.isEmpty, !nameIsDuplicate else { return }
                    onSave(trimmed)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(trimmed.isEmpty || nameIsDuplicate)
            }
        }
        .padding(20)
    }
}

/// One preset, one row (brandbook 7.5). Tools at its right, so the active row is marked
/// by the radio mark at its left. Your own presets carry the grip, the pencil and the
/// trash, always shown: nothing on a row changes under the pointer.
struct PresetRowView: View {
    let preset: EQPreset
    let isActive: Bool
    /// The active preset no longer matches the sound. The Update pill is the only
    /// way to save into a preset, so it can only ever write the active one.
    var isModified = false
    /// Your own presets can be dragged, and show a grip for it; the built-in ones
    /// keep an empty slot of the same width, so the names line up.
    var isReorderable = false
    let onApply: () -> Void
    let onUpdate: () -> Void
    let onDelete: () -> Void
    let onRename: () -> Void

    @State private var showConfirmDelete = false

    var body: some View {
        HStack {
            // 8pt between grip, mark and name, the one gap a row uses.
            HStack(spacing: 8) {
                if isReorderable {
                    // The band label's grey, .secondary, as in every app.
                    DragGrip()
                        .foregroundStyle(.secondary)
                        .help("Drag to reorder")
                } else {
                    Color.clear.frame(width: DragGrip.width, height: 1)
                }
                ActiveDot(isActive: isActive)
                // Brandbook 3.2 and 7.5: names in a row are 13pt, one weight.
                Text(preset.name)
                    .font(.system(size: 13))
                    .lineLimit(1)
            }

            Spacer()

            // Pill, pencil and trash in one trailing group, 8pt apart, the last of
            // them on the row's margin.
            HStack(spacing: 8) {
                if isModified {
                    // Its own button inside the tappable row: a click on the pill
                    // updates the preset and does not also re-apply it.
                    Button(action: onUpdate) {
                        Text("Update")
                            // Brandbook 3.2: every red button label is 12pt semibold.
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background { Capsule().fill(AppColors.brand) }
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PressedButtonStyle())
                    .help("Save the current sound into this preset")
                }

                if !preset.isDefault {
                    Button(action: onRename) {
                        Image(systemName: "pencil")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(PressedButtonStyle())
                    .help("Rename")

                    Button(action: { showConfirmDelete = true }) {
                        // The text colour, never red (brandbook 7.5): system red at 0.7
                        // barely showed on the panel (Goran, 2026-12-19, in Imperator CRT
                        // Overlay), and brand red, tried here, was turned down too
                        // (Goran, 2026-12-20).
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                    }
                    .buttonStyle(PressedButtonStyle())
                    .help("Delete")
                }
            }
        }
        .listRow(onTap: onApply)
        .accessibilityAddTraits(.isButton)
        .alert("Delete preset?", isPresented: $showConfirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive, action: onDelete)
        } message: {
            Text("Delete \"\(preset.name)\"? This cannot be undone.")
        }
    }
}

/// The move SwiftUI hands over when a dragged row is dropped, applied to the list.
/// Apple's own example for a single list (SwiftUI, reorderable containers): the
/// moved items come out in their order and go back in before `destination`, or at
/// the end.
extension ReorderDifference where CollectionID == ReorderableSingleCollectionIdentifier {
    func apply<C>(to collection: inout C)
        where C: RangeReplaceableCollection, C.Element: Identifiable, C.Element.ID == ItemID
    {
        let moving = Set(sources)
        guard !moving.isEmpty else { return }
        var moved: [C.Element] = []
        moved.reserveCapacity(moving.count)
        collection.removeAll { element in
            guard moving.contains(element.id) else { return false }
            moved.append(element)
            return true
        }
        switch destination.position {
        case .before(let id):
            let index = collection.firstIndex { $0.id == id } ?? collection.endIndex
            collection.insert(contentsOf: moved, at: index)
        case .end:
            collection.append(contentsOf: moved)
        }
    }
}
