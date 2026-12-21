import SwiftUI

struct OutputDeviceView: View {
    @EnvironmentObject var engine: AudioEngine
    @EnvironmentObject var store: EQStore

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CollapsibleHeader(title: "OUTPUT DEVICE", isExpanded: $store.outputDevicesExpanded)

            if store.outputDevicesExpanded {
                // Brandbook 7.5: 4pt between rows, in a list inset of 8pt at the
                // sides and 6pt above. The band already holds 16pt, so the list
                // reaches 8pt back out, and each row's own 8pt of padding puts its
                // content on the 16pt edge, under the section title.
                VStack(spacing: 4) {
                    ForEach(engine.availableOutputDevices) { device in
                        DeviceRowView(
                            name: device.name,
                            isActive: device.uid == engine.activeOutputUID,
                            onSelect: { engine.selectOutputDevice(uid: device.uid) }
                        )
                    }
                }
                .padding(.horizontal, -8)
                .padding(.top, 6)
            }
        }
        .clipped()
    }
}

/// One output, one row. Brandbook 7.5: a row with nothing else at its right marks the
/// chosen one with the switch there, as Imperator DefaultBrowser's browsers do. The row
/// is the control: a click on it chooses, and the switch takes no click of its own,
/// which also rules out switching every output off.
struct DeviceRowView: View {
    let name: String
    let isActive: Bool
    let onSelect: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.system(size: 13))
                .lineLimit(1)
            Spacer(minLength: 8)
            Toggle(name, isOn: .constant(isActive))
                .brandSwitch(anchor: .trailing)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        // The switch keeps a 24pt layout height; the row is held to 16 (7.2).
        .frame(height: 16)
        .listRow(onTap: onSelect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}
