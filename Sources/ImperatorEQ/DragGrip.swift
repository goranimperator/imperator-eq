import SwiftUI

/// Lucide `grip-vertical`, two columns of three dots, at the left of a row you
/// can drag to reorder. The same grip imperator-menu-bar-folders and
/// imperator-dock-folder draw, and the same reordering: see `PresetManagerView`.
///
/// The sizes are half-points, not the 3.33pt and 1.67pt that Lucide's 24-unit
/// box gives at 20pt. A fraction like that falls between device pixels, and each
/// dot rounds by where it happens to land, so they come out visibly unequal.
/// Half-points are exact at 2x.
///
/// Drawn rather than added to `LucideIcons`. Do not swap it for a stock symbol:
/// `line.3.horizontal` and the other hamburger glyphs are far wider than this
/// grip's 8.5 pt.
///
/// Carries no colour of its own: the caller sets `foregroundStyle`.
struct DragGrip: View {
    private static let dot: CGFloat = 3.5
    private static let columnGap: CGFloat = 1.5
    private static let rowGap: CGFloat = 2.5

    /// Two dots and the gap between them.
    static let width: CGFloat = dot * 2 + columnGap
    /// Three dot rows and the two gaps between them.
    static let height: CGFloat = dot * 3 + rowGap * 2

    var body: some View {
        VStack(spacing: Self.rowGap) {
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: Self.columnGap) {
                    Circle().frame(width: Self.dot, height: Self.dot)
                    Circle().frame(width: Self.dot, height: Self.dot)
                }
            }
        }
    }
}
