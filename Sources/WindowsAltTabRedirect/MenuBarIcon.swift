import AppKit
import CoreGraphics

enum MenuBarIcon {
    static func image(active: Bool, accessibilityDescription: String) -> NSImage {
        let size = NSSize(width: 21, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setAllowsAntialiasing(true)
            ctx.setShouldAntialias(true)
            ctx.setStrokeColor(NSColor.black.cgColor)
            ctx.setFillColor(NSColor.black.cgColor)

            // 1. Geometric macOS Command symbol (⌘) in lower-left
            drawCommandSymbol(
                in: ctx,
                rect: CGRect(x: 0.9, y: 1.3, width: 8.6, height: 8.6),
                lineWidth: active ? 1.38 : 1.25
            )

            // 2. Curved redirect arrow sweeping toward the Windows panes
            drawRedirectArrow(in: ctx, lineWidth: active ? 1.45 : 1.3)

            // 3. Four-pane Windows motif in upper-right
            if active {
                drawFilledWindowsPanes(in: ctx, rect: CGRect(x: 10.3, y: 8.4, width: 9.2, height: 8.4))
            } else {
                drawOutlinedWindowsPanes(in: ctx, rect: CGRect(x: 10.2, y: 8.3, width: 9.4, height: 8.5))
            }

            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = accessibilityDescription
        return image
    }

    private static func drawCommandSymbol(in ctx: CGContext, rect: CGRect, lineWidth: CGFloat) {
        let cx = rect.midX
        let cy = rect.midY
        let u = (min(rect.width, rect.height) - lineWidth) / 6.0

        let path = CGMutablePath()
        path.move(to: CGPoint(x: cx - u, y: cy + 2 * u))
        path.addArc(
            center: CGPoint(x: cx - 2 * u, y: cy + 2 * u),
            radius: u,
            startAngle: 0,
            endAngle: -.pi / 2,
            clockwise: false
        )
        path.addLine(to: CGPoint(x: cx + 2 * u, y: cy + u))
        path.addArc(
            center: CGPoint(x: cx + 2 * u, y: cy + 2 * u),
            radius: u,
            startAngle: -.pi / 2,
            endAngle: .pi,
            clockwise: false
        )
        path.addLine(to: CGPoint(x: cx + u, y: cy - 2 * u))
        path.addArc(
            center: CGPoint(x: cx + 2 * u, y: cy - 2 * u),
            radius: u,
            startAngle: .pi,
            endAngle: .pi / 2,
            clockwise: false
        )
        path.addLine(to: CGPoint(x: cx - 2 * u, y: cy - u))
        path.addArc(
            center: CGPoint(x: cx - 2 * u, y: cy - 2 * u),
            radius: u,
            startAngle: .pi / 2,
            endAngle: 0,
            clockwise: false
        )
        path.closeSubpath()

        ctx.saveGState()
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawRedirectArrow(in ctx: CGContext, lineWidth: CGFloat) {
        ctx.saveGState()
        ctx.setLineWidth(lineWidth)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)

        let shaft = CGMutablePath()
        shaft.move(to: CGPoint(x: 10.6, y: 2.9))
        shaft.addQuadCurve(
            to: CGPoint(x: 14.5, y: 6.4),
            control: CGPoint(x: 13.7, y: 3.2)
        )
        ctx.addPath(shaft)
        ctx.strokePath()

        let head = CGMutablePath()
        head.move(to: CGPoint(x: 12.1, y: 5.8))
        head.addLine(to: CGPoint(x: 14.7, y: 6.6))
        head.addLine(to: CGPoint(x: 15.1, y: 3.9))
        ctx.addPath(head)
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawOutlinedWindowsPanes(in ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        ctx.setLineWidth(1.3)
        let frame = rect.insetBy(dx: 0.65, dy: 0.65)
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 1.7, cornerHeight: 1.7, transform: nil))
        ctx.strokePath()

        ctx.setLineWidth(1.0)
        ctx.move(to: CGPoint(x: rect.midX, y: rect.minY + 0.8))
        ctx.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 0.8))
        ctx.move(to: CGPoint(x: rect.minX + 0.8, y: rect.midY))
        ctx.addLine(to: CGPoint(x: rect.maxX - 0.8, y: rect.midY))
        ctx.strokePath()
        ctx.restoreGState()
    }

    private static func drawFilledWindowsPanes(in ctx: CGContext, rect: CGRect) {
        let gap: CGFloat = 1.2
        let paneWidth = (rect.width - gap) / 2.0
        let paneHeight = (rect.height - gap) / 2.0

        for row in 0..<2 {
            for col in 0..<2 {
                let pane = CGRect(
                    x: rect.minX + CGFloat(col) * (paneWidth + gap),
                    y: rect.minY + CGFloat(row) * (paneHeight + gap),
                    width: paneWidth,
                    height: paneHeight
                )
                ctx.addPath(CGPath(roundedRect: pane, cornerWidth: 1.0, cornerHeight: 1.0, transform: nil))
                ctx.fillPath()
            }
        }
    }
}
