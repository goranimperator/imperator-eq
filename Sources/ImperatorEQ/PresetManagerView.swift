import SwiftUI

struct PresetManagerView: View {
    @EnvironmentObject var store: EQStore

    @State private var showSaveSheet = false
    @State private var editingPreset: EQPreset?
    @State private var draggingPresetId: UUID?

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

                    // Never empty: the built-in presets cannot be deleted.
                    VStack(spacing: 4) {
                        ForEach(store.presets) { preset in
                            PresetRowView(
                                preset: preset,
                                isActive: store.activePresetId == preset.id,
                                isModified: store.activePresetId == preset.id && !preset.isDefault
                                    && store.differs(from: preset),
                                onApply: { store.applyPreset(preset) },
                                onUpdate: { store.updatePreset(preset) },
                                onDelete: { store.deletePreset(preset) },
                                onRename: { editingPreset = preset }
                            )
                            .onDrag {
                                draggingPresetId = preset.id
                                return NSItemProvider(object: preset.id.uuidString as NSString)
                            }
                            .onDrop(of: [.text], delegate: PresetDropDelegate(
                                targetId: preset.id,
                                store: store,
                                draggingId: $draggingPresetId
                            ))
                        }
                    }
                }
                .padding(.top, 8)
            }
        }
        .clipped()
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

struct PresetDropDelegate: DropDelegate {
    let targetId: UUID
    let store: EQStore
    @Binding var draggingId: UUID?

    /// A built-in row is no place to drop on: refused here, so the pointer shows it,
    /// rather than accepted and then ignored.
    private var targetIsBuiltIn: Bool {
        store.presets.first { $0.id == targetId }?.isDefault ?? true
    }

    func validateDrop(info: DropInfo) -> Bool {
        draggingId != nil && !targetIsBuiltIn && info.hasItemsConforming(to: [.text])
    }

    /// Moves only when the dropped text is the id of the row being dragged. A drag
    /// that ended elsewhere leaves `draggingId` set, and text dragged in from
    /// another app must not then move that row.
    func performDrop(info: DropInfo) -> Bool {
        guard !targetIsBuiltIn, let fromId = draggingId, let provider = info.itemProviders(for: [.text]).first else { return false }
        let store = store
        let target = targetId
        _ = provider.loadObject(ofClass: NSString.self) { object, _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    if (object as? String) == fromId.uuidString { store.movePreset(fromId: fromId, toId: target) }
                }
            }
        }
        draggingId = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}

struct PresetRowView: View {
    let preset: EQPreset
    let isActive: Bool
    /// The active preset no longer matches the sound. The Update pill is the only
    /// way to save into a preset, so it can only ever write the active one.
    var isModified = false
    let onApply: () -> Void
    let onUpdate: () -> Void
    let onDelete: () -> Void
    let onRename: () -> Void

    @State private var isHovered = false
    @State private var showConfirmDelete = false

    var body: some View {
        HStack {
            HStack(spacing: 6) {
                ActiveDot(isActive: isActive)
                Text(preset.name)
                    .font(.system(size: 10, weight: isActive ? .medium : .regular))
                    .lineLimit(1)
            }

            Spacer()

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

            if isHovered && !preset.isDefault {
                HStack(spacing: 8) {
                    HoverButton(action: onRename) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10))
                    }

                    HoverButton(action: { showConfirmDelete = true }) {
                        Image(systemName: "trash")
                            .font(.system(size: 10))
                            .foregroundStyle(.red.opacity(0.7))
                    }
                }
            }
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
