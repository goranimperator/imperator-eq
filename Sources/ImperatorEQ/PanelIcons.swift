import AppKit

/// The three small icons of the panel: plus, check and reset. Drawn here as
/// strokes on a 24-unit grid with round caps and joins, so they match the menu
/// bar glyph (`StatusItemIcon`) and need no icon set or third-party notice.
/// Template images, so they take the colour of the text next to them.
enum PanelIcons {
    static let plus = make { path in
        path.move(to: NSPoint(x: 5, y: 12)); path.line(to: NSPoint(x: 19, y: 12))
        path.move(to: NSPoint(x: 12, y: 5)); path.line(to: NSPoint(x: 12, y: 19))
    }

    static let check = make { path in
        path.move(to: NSPoint(x: 4.5, y: 12.5))
        path.line(to: NSPoint(x: 9.5, y: 7.5))
        path.line(to: NSPoint(x: 19.5, y: 17.5))
    }

    /// An open circle, a gap at the lower left, and an arrowhead at the upper
    /// end where it turns back counter-clockwise.
    static let reset = make { path in
        let centre = NSPoint(x: 12, y: 12)
        let radius: CGFloat = 7.5
        path.appendArc(withCenter: centre, radius: radius, startAngle: -135, endAngle: 120)
        let tip = NSPoint(x: centre.x + radius * cos(120 * .pi / 180),
                          y: centre.y + radius * sin(120 * .pi / 180))
        // The arc runs counter-clockwise, so at 120 degrees it heads down-left.
        let heading: CGFloat = (120 + 90) * .pi / 180
        for turn in [CGFloat.pi * 0.75, -CGFloat.pi * 0.75] {
            let angle = heading + turn
            path.move(to: tip)
            path.line(to: NSPoint(x: tip.x + 4.5 * cos(angle), y: tip.y + 4.5 * sin(angle)))
        }
    }

    private static func make(_ draw: @escaping (NSBezierPath) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: 24, height: 24), flipped: false) { _ in
            let path = NSBezierPath()
            draw(path)
            path.lineWidth = 2.2
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            NSColor.black.setStroke()
            path.stroke()
            return true
        }
        image.isTemplate = true
        return image
    }
}
