import SwiftUI

/// Brandbook 7.20: equal-width choice buttons in one row, exactly one filled with the
/// brand colour, so the current choice reads from across the room. Buttons write only when
/// pressed; a Picker over stored state writes to its binding when the window opens.
struct SegmentRow<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: 6) { content() }
    }
}

struct SegmentButton: View {
    let label: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(SegmentStyle(selected: selected))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// No hover state: only the pressed fill and the brand fill of the chosen option.
private struct SegmentStyle: ButtonStyle {
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        let fill: Color = selected
            ? AppColors.brand
            : Color.white.opacity(configuration.isPressed ? 0.20 : 0.10)
        configuration.label
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background { RoundedRectangle(cornerRadius: 6, style: .continuous).fill(fill) }
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}
