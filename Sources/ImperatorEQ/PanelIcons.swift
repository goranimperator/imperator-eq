import AppKit

/// The house reset icon (brandbook 7.21), the one icon of the panel drawn here.
/// Drawn rather than an SF Symbol: `arrow.counterclockwise` sets its arrowhead on the
/// circle, and the book draws its own (D-88). Plus and check are Apple's `plus` and
/// `checkmark`. Strokes on a 24-unit grid with round caps and joins, as a template
/// image, so it takes the colour of the text next to it. `nonisolated` for the reason
/// `StatusItemIcon` gives.
nonisolated enum PanelIcons {

    /// A circle that runs counter-clockwise from 9 o'clock almost all the way round,
    /// a short straight tail along its tangent, and a right-angle arrowhead whose two
    /// arms flank that tail. The arms point up and right, 90 degrees apart, with the
    /// tail coming in between them at 45, so neither arm touches the circle. An
    /// arrowhead set straight on the curve instead ran its inner arm into the circle's
    /// stroke (Goran, 2026-12-20).
    static let reset = make { path in
        let centre = NSPoint(x: 12, y: 12)
        let radius: CGFloat = 9
        // From 9 o'clock counter-clockwise round to half past ten: 315 degrees.
        path.appendArc(withCenter: centre, radius: radius, startAngle: 180, endAngle: 135, clockwise: false)
        // On to the tip along the tangent at half past ten, which heads down-left.
        let end = path.currentPoint
        let step: CGFloat = 4 / CGFloat(2).squareRoot()
        let tip = NSPoint(x: end.x - step, y: end.y - step)
        path.line(to: tip)
        path.move(to: NSPoint(x: tip.x, y: tip.y + 5))
        path.line(to: tip)
        path.line(to: NSPoint(x: tip.x + 5, y: tip.y))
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
