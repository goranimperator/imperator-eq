import SwiftUI

/// Brandbook 7.1: a plain button with no hover state. Text and icons stay at full opacity
/// whatever the pointer does; the only feedback is 0.7 while the mouse button is down.
struct PressedButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.primary)
            .opacity(configuration.isPressed ? 0.7 : 1.0)
    }
}
