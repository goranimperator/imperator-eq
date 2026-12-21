import AppKit

/// The app's glyph, used by the menu bar item and by the popover header.
///
/// Brandbook 16.1 keeps the sigil out of the header: the header carries the
/// app's own icon. Sharing one source between the two means the glyph in the
/// menu bar and the glyph above the popover cannot drift apart, which is what
/// happened while the header drew the `waveform` SF Symbol and the status item
/// drew this.
///
/// Drawn here, not taken from an icon set: six vertical strokes with round
/// ends on a 24-unit grid, uneven in height like a sound wave. It is a template
/// image, so AppKit tints it for the menu bar and for the header's foreground
/// style. `nonisolated`, because AppKit may call an image's drawing handler on
/// whatever thread draws it, where a main-actor handler would trap.
///
/// Drawn rather than an SF Symbol: this is the app's own mark, in the menu bar and the
/// panel header, and it has to read as this app at a glance (brandbook 8.1). The nearest
/// symbol, `slider.vertical.3`, would make it look like any settings icon (D-88, Goran 2026-12-21).
nonisolated enum StatusItemIcon {
    /// Each bar: x, then the bottom and top of the stroke, in 24-unit
    /// coordinates measured from the top of the glyph.
    private static let bars: [(x: CGFloat, top: CGFloat, bottom: CGFloat)] = [
        (2, 10, 13), (6, 6, 17), (10, 3, 21), (14, 8, 15), (18, 5, 18), (22, 10, 13),
    ]

    /// Brandbook 8.1: 18 x 18pt, template, in a `.squareLength` status item.
    /// The header asks for 16 so the glyph sits with the headline rather than
    /// over it. Every measure scales with `size`.
    static func make(size: CGFloat = 18) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: true) { rect in
            let unit = rect.width / 24
            let path = NSBezierPath()
            for bar in bars {
                path.move(to: NSPoint(x: bar.x * unit, y: bar.top * unit))
                path.line(to: NSPoint(x: bar.x * unit, y: bar.bottom * unit))
            }
            path.lineWidth = 2 * unit
            path.lineCapStyle = .round
            NSColor.black.setStroke()
            path.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
