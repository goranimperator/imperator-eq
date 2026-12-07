import SwiftUI

struct PresetManagerView: View {
    @EnvironmentObject var store: EQStore

    @State private var showSaveSheet = false
    @State private var editingPreset: EQPreset?

    /// Display order as preset ids. Follows the store, except while a row is
    /// lifted, when it is the live order the other rows slide into.
    @State private var order: [UUID] = []
    @State private var lifted: LiftedRow?
    /// True while the pointer holds a row. A gesture that is cancelled (the panel
    /// closes mid-drag) never reaches `onEnded` but does reset this, which is how
    /// a lifted row is put down again.
    @GestureState private var isDragging = false
    /// Height of one row, measured off a rendered one.
    @State private var rowHeight: CGFloat = 25

    private struct LiftedRow {
        let id: UUID
        /// Pointer position in the list's coordinate space.
        var pointerY: CGFloat
        /// Pointer minus row centre when lifted, so the row stays where it was
        /// grabbed instead of jumping to centre on the pointer.
        let grab: CGFloat
        let startOrder: [UUID]
    }

    private static let space = "presetList"
    private static let rowSpacing: CGFloat = 4
    private static let visibleRows = 5
    /// The same settle imperator-menu-bar-folders and imperator-dock-folder use,
    /// so all three reorder alike.
    private static let settle = Animation.spring(response: 0.32, dampingFraction: 0.8)

    private var pitch: CGFloat { rowHeight + Self.rowSpacing }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CollapsibleHeader(title: "PRESETS", detail: store.activePreset?.name, isExpanded: $store.presetsExpanded)

            if store.presetsExpanded {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Spacer()
                        HoverButton(action: { showSaveSheet = true }) {
                            HStack(spacing: 4) {
                                PanelIcon(LucideIcons.plus)
                                Text("Save current as new preset")
                                    .font(.caption)
                            }
                        }
                    }

                    // Never empty: the built-in presets cannot be deleted. Positioned
                    // rows rather than a List or a drop target: the row you drag lifts
                    // and follows the pointer while the others slide out of its way,
                    // as in imperator-menu-bar-folders and imperator-dock-folder.
                    GeometryReader { geo in
                      // Five rows tall at most, the number the built-in presets fill
                      // before any of yours: past that the list scrolls.
                      ScrollView(.vertical) {
                        ZStack(alignment: .topLeading) {
                            ForEach(orderedPresets) { preset in
                                presetRow(preset)
                                    .frame(width: geo.size.width)
                                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                                        if height > 0 && abs(height - rowHeight) > 0.5 { rowHeight = height }
                                    }
                                    .scaleEffect(lifted?.id == preset.id ? 1.03 : 1)
                                    .shadow(
                                        color: .black.opacity(lifted?.id == preset.id ? 0.45 : 0),
                                        radius: lifted?.id == preset.id ? 12 : 0,
                                        y: lifted?.id == preset.id ? 6 : 0
                                    )
                                    .position(x: geo.size.width / 2, y: centerY(of: preset))
                                    .zIndex(lifted?.id == preset.id ? 1 : 0)
                                    .animation(Self.settle, value: lifted?.id == preset.id)
                            }
                        }
                        .frame(width: geo.size.width, height: listHeight, alignment: .topLeading)
                        .coordinateSpace(name: Self.space)
                      }
                    }
                    .frame(height: min(listHeight, maxListHeight))
                }
                .padding(.top, 8)
            }
        }
        // Clips the list while a section opens or closes, with room around it for
        // the shadow and the scale of a row held up in a drag.
        .clipShape(Rectangle().inset(by: -16))
        .onAppear { order = store.presets.map(\.id) }
        .onChange(of: isDragging) { _, dragging in
            if !dragging { drop() }
        }
        .onChange(of: store.presets.map(\.id)) { _, ids in
            // Saving, deleting and a committed reorder all land here.
            guard lifted == nil, ids != order else { return }
            withAnimation(Self.settle) { order = ids }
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
}

extension PresetManagerView {
    @ViewBuilder
    fileprivate func presetRow(_ preset: EQPreset) -> some View {
        let row = PresetRowView(
            preset: preset,
            isActive: store.activePresetId == preset.id,
            isModified: store.activePresetId == preset.id && !preset.isDefault && store.differs(from: preset),
            isReorderable: !preset.isDefault,
            onApply: { store.applyPreset(preset) },
            onUpdate: { store.updatePreset(preset) },
            onDelete: { store.deletePreset(preset) },
            onRename: { editingPreset = preset }
        )
        if preset.isDefault {
            row
        } else {
            row
                // minimumDistance 3, so a click that does not move still reaches
                // the row's own tap and its buttons.
                .simultaneousGesture(
                    DragGesture(minimumDistance: 3, coordinateSpace: .named(Self.space))
                        .updating($isDragging) { _, state, _ in state = true }
                        .onChanged { value in drag(preset, value) }
                        .onEnded { _ in drop() }
                )
                .accessibilityAction(named: "Move Up") { move(preset, by: -1) }
                .accessibilityAction(named: "Move Down") { move(preset, by: 1) }
        }
    }

    /// The most rows the list shows without scrolling: as many as the built-in
    /// presets, so a fresh install scrolls nothing and every preset of your own
    /// adds a row to scroll to.
    fileprivate var maxListHeight: CGFloat {
        CGFloat(Self.visibleRows) * pitch - Self.rowSpacing
    }

    fileprivate var listHeight: CGFloat {
        max(CGFloat(store.presets.count) * pitch - Self.rowSpacing, 0)
    }

    fileprivate var orderedPresets: [EQPreset] {
        let byId = Dictionary(store.presets.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<UUID>()
        var result: [EQPreset] = []
        for id in order {
            if let preset = byId[id], seen.insert(id).inserted { result.append(preset) }
        }
        for preset in store.presets where seen.insert(preset.id).inserted { result.append(preset) }
        return result
    }

    fileprivate func centerY(of preset: EQPreset) -> CGFloat {
        if let lifted, lifted.id == preset.id {
            // Follows the pointer, but stays among your own presets: it never
            // rides over the built-in rows, which it cannot be dropped on.
            let centre = lifted.pointerY - lifted.grab
            guard let first = userSlots.first, let last = userSlots.last else { return centre }
            return min(max(centre, CGFloat(first) * pitch + rowHeight / 2),
                       CGFloat(last) * pitch + rowHeight / 2)
        }
        let index = order.firstIndex(of: preset.id) ?? order.count
        return CGFloat(index) * pitch + rowHeight / 2
    }

    /// The slots in `order` that hold your own presets. The built-in rows keep
    /// theirs, so a drag moves only among these, whatever sits between them.
    private var userSlots: [Int] {
        order.indices.filter { index in store.presets.first { $0.id == order[index] }?.isDefault == false }
    }

    /// `order` with `id` moved to the `k`th of your own slots, the others shifting along
    /// in theirs.
    private func order(placing id: UUID, atUserIndex k: Int) -> [UUID] {
        let slots = userSlots
        var own = slots.map { order[$0] }
        guard let from = own.firstIndex(of: id) else { return order }
        own.remove(at: from)
        own.insert(id, at: min(max(k, 0), own.count))
        var result = order
        for (slot, owned) in zip(slots, own) { result[slot] = owned }
        return result
    }

    fileprivate func drag(_ preset: EQPreset, _ value: DragGesture.Value) {
        if lifted == nil {
            lifted = LiftedRow(
                id: preset.id,
                pointerY: value.startLocation.y,
                grab: value.startLocation.y - centerY(of: preset),
                startOrder: order
            )
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        }
        guard var current = lifted, current.id == preset.id else { return }
        current.pointerY = value.location.y
        lifted = current

        // The slot of your own whose centre is nearest the row being dragged.
        let rowCenter = current.pointerY - current.grab
        let slots = userSlots
        guard let nearest = slots.indices.min(by: {
            abs(CGFloat(slots[$0]) * pitch + rowHeight / 2 - rowCenter)
                < abs(CGFloat(slots[$1]) * pitch + rowHeight / 2 - rowCenter)
        }) else { return }
        let next = order(placing: preset.id, atUserIndex: nearest)
        if next != order {
            withAnimation(Self.settle) { order = next }
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    /// Ends a drag, however it ended: released, or cancelled because the panel
    /// closed. The order is saved, or the list is put back as the store has it.
    fileprivate func drop() {
        guard let current = lifted else { return }
        withAnimation(Self.settle) { lifted = nil }
        if order != current.startOrder { commitOrder() }
    }

    /// The keyboard and VoiceOver path: a row only a pointer can move is half a control.
    fileprivate func move(_ preset: EQPreset, by step: Int) {
        guard let k = userSlots.firstIndex(where: { order[$0] == preset.id }) else { return }
        let next = order(placing: preset.id, atUserIndex: k + step)
        guard next != order else { return }
        withAnimation(Self.settle) { order = next }
        commitOrder()
    }

    private func commitOrder() {
        let own = order.filter { id in store.presets.first { $0.id == id }?.isDefault == false }
        if !store.reorderUserPresets(to: own) {
            withAnimation(Self.settle) { order = store.presets.map(\.id) }
        }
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
                    .textFieldStyle(.roundedBorder)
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

    @State private var isHovered = false
    @State private var showConfirmDelete = false

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                if isReorderable {
                    DragGrip()
                        .foregroundStyle(.tertiary)
                        .help("Drag to reorder")
                } else {
                    // The grip's height too, not only its width: every row has to be
                    // as tall as the next, because the list lays them out on one pitch.
                    Color.clear.frame(width: DragGrip.width, height: DragGrip.height)
                }
                ActiveDot(isActive: isActive)
                Text(preset.name)
                    .font(.system(size: 10, weight: isActive ? .medium : .regular))
                    .lineLimit(1)
            }

            Spacer()

            // Pill, pencil and trash share one trailing group whose spacing collapses
            // with the buttons, so at rest the last thing in the row sits on the
            // margin and, once they have slid in, it is still the last thing, on
            // the same margin. Spacing left at a constant would hold open the gap
            // where the hidden buttons are. The same slide as the eye and trash in
            // imperator-menu-bar-folders and imperator-dock-folder.
            let showsTools = isHovered && !preset.isDefault
            HStack(spacing: showsTools ? 8 : 0) {
                if isModified {
                    // A red pill, the same fill as Update preset in the panel's update bar.
                    Button(action: onUpdate) {
                        Text("Update")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(AppColors.brand))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .help("Save the current sound into this preset")
                }

                HStack(spacing: showsTools ? 8 : 0) {
                    HoverButton(action: onRename) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10))
                    }
                    .frame(width: showsTools ? nil : 0)
                    .opacity(showsTools ? 1 : 0)
                    .clipped()
                    .allowsHitTesting(showsTools)
                    .accessibilityHidden(!showsTools)

                    HoverButton(action: { showConfirmDelete = true }) {
                        Image(systemName: "trash")
                            .font(.system(size: 10))
                            .foregroundStyle(.red.opacity(0.7))
                    }
                    .frame(width: showsTools ? nil : 0)
                    .opacity(showsTools ? 1 : 0)
                    .clipped()
                    .allowsHitTesting(showsTools)
                    .accessibilityHidden(!showsTools)
                }
            }
            .animation(.easeInOut(duration: 0.15), value: showsTools)
        }
        .listRow(isHovered: $isHovered, onTap: onApply)
        .alert("Delete preset?", isPresented: $showConfirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive, action: onDelete)
        } message: {
            Text("Delete \"\(preset.name)\"? This cannot be undone.")
        }
    }
}
