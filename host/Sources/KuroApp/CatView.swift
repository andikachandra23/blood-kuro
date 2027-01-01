import AppKit

enum CatPose { case sit, walk, sleep }

/// Kucing hitam K01 badan penuh: kepala, telinga, mata, kumis, badan, kaki, ekor.
/// Pose, arah hadap, dan kemajuan animasi diatur CatController.
final class CatView: NSView {
    private let state: KuroState
    private var dragAnchor: NSPoint?
    private var dragged = false

    var pose: CatPose = .sit
    var facing: CGFloat = 1
    private var phase: CGFloat = 0
    private var nextBlink: CGFloat = 2.5
    private var blink: CGFloat = 1

    var onClick: (() -> Void)?
    var onDragEnd: (() -> Void)?

    private let black = NSColor(calibratedWhite: 0.05, alpha: 1)
    private let rim = NSColor(calibratedWhite: 0.62, alpha: 0.85)
    private let gold = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.16, alpha: 1)

    init(frame: NSRect, state: KuroState) {
        self.state = state
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("tidak dipakai") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Kemajuan animasi; dipanggil CatController pada tiap tick.
    func advance(_ dt: CGFloat) {
        phase += dt
        if blink < 1 {
            blink = min(1, blink + dt * 5)
        } else {
            nextBlink -= dt
            if nextBlink <= 0 {
                blink = max(0.15, blink - dt * 9)
                if blink <= 0.15 { nextBlink = CGFloat.random(in: 2.0...6.0) }
            }
        }
        needsDisplay = true
    }

    /// Tidur: mata terpejam tetap, tidak perlu berkedip.
    func closeEyes() { blink = 0.15; needsDisplay = true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        let zone = NSRect(x: bounds.minX + bounds.width * 0.10, y: bounds.minY + bounds.height * 0.02,
                          width: bounds.width * 0.82, height: bounds.height * 0.86)
        return zone.contains(local) ? self : nil
    }

    private func pt(_ r: NSRect, _ x: CGFloat, _ y: CGFloat) -> NSPoint {
        NSPoint(x: r.minX + r.width * x, y: r.minY + r.height * y)
    }

    private func oval(_ r: NSRect, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: r.minX + r.width * x, y: r.minY + r.height * y,
                                    width: r.width * w, height: r.height * h))
    }

    private func tri(_ r: NSRect, _ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ c: (CGFloat, CGFloat)) -> NSBezierPath {
        let path = NSBezierPath()
        path.move(to: pt(r, a.0, a.1))
        path.line(to: pt(r, b.0, b.1))
        path.line(to: pt(r, c.0, c.1))
        path.close()
        return path
    }

    private func paint(_ paths: [NSBezierPath], _ r: NSRect) {
        black.setFill()
        for path in paths { path.fill() }
        rim.setStroke()
        for path in paths {
            path.lineWidth = max(0.8, r.width * 0.008)
            path.stroke()
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        let r = bounds
        NSGraphicsContext.saveGraphicsState()
        if facing < 0 {
            let flip = NSAffineTransform()
            flip.translateX(by: r.midX, yBy: 0)
            flip.scaleX(by: -1, yBy: 1)
            flip.translateX(by: -r.midX, yBy: 0)
            flip.concat()
        }
        switch pose {
        case .sit: drawSit(r)
        case .walk: drawWalk(r)
        case .sleep: drawSleep(r)
        }
        NSGraphicsContext.restoreGraphicsState()
        drawLabel(r)
    }

    private func drawLabel(_ r: NSRect) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: max(9, r.width * 0.085), weight: .medium),
            .foregroundColor: NSColor(calibratedWhite: 1.0, alpha: 0.95)
        ]
        let text = state.statusText as NSString
        let size = text.size(withAttributes: attrs)
        let pill = NSRect(x: r.midX - size.width / 2 - 5, y: r.minY,
                          width: size.width + 10, height: size.height + 3)
        NSColor(calibratedWhite: 0.05, alpha: 0.55).setFill()
        NSBezierPath(roundedRect: pill, xRadius: pill.height / 2, yRadius: pill.height / 2).fill()
        text.draw(at: NSPoint(x: pill.minX + 5, y: pill.minY + 1.5), withAttributes: attrs)
    }

    private func drawSit(_ r: NSRect) {
        let sway = sin(phase * 2.2) * 0.05
        let tail = NSBezierPath()
        tail.move(to: pt(r, 0.72, 0.26))
        tail.curve(to: pt(r, 0.92 + sway, 0.50 + sway),
                   controlPoint1: pt(r, 0.94, 0.18),
                   controlPoint2: pt(r, 0.97 + sway, 0.34))
        tail.lineWidth = max(2.5, r.width * 0.055)
        tail.lineCapStyle = .round
        black.setStroke()
        tail.stroke()

        paint([oval(r, 0.27, 0.05, 0.46, 0.50), oval(r, 0.28, 0.42, 0.44, 0.42),
               tri(r, (0.33, 0.74), (0.30, 0.97), (0.45, 0.86)),
               tri(r, (0.67, 0.74), (0.70, 0.97), (0.55, 0.86))], r)
        paint([NSBezierPath(roundedRect: NSRect(x: r.minX + r.width * 0.34, y: r.minY + r.height * 0.03,
                                                width: r.width * 0.13, height: r.height * 0.12),
                            xRadius: r.width * 0.06, yRadius: r.width * 0.06),
               NSBezierPath(roundedRect: NSRect(x: r.minX + r.width * 0.53, y: r.minY + r.height * 0.03,
                                                width: r.width * 0.13, height: r.height * 0.12),
                            xRadius: r.width * 0.06, yRadius: r.width * 0.06)], r)

        NSColor(calibratedWhite: 0.24, alpha: 1).setFill()
        tri(r, (0.345, 0.80), (0.335, 0.93), (0.42, 0.855)).fill()
        tri(r, (0.655, 0.80), (0.665, 0.93), (0.58, 0.855)).fill()

        drawEyes(r, open: max(0.12, blink), centers: [0.395, 0.605], y: 0.655)

        NSColor(calibratedWhite: 0.30, alpha: 1).setFill()
        tri(r, (0.47, 0.575), (0.53, 0.575), (0.50, 0.545)).fill()
        let whisker = NSBezierPath()
        whisker.lineWidth = max(0.6, r.width * 0.006)
        for (sx, dy, ex) in [(0.44, 0.02, 0.20), (0.44, -0.01, 0.18), (0.56, 0.02, 0.80), (0.56, -0.01, 0.82)] {
            whisker.move(to: pt(r, sx, 0.545 + dy))
            whisker.line(to: pt(r, ex, 0.525 + dy * 1.5))
        }
        NSColor(calibratedWhite: 0.78, alpha: 0.75).setStroke()
        whisker.stroke()
    }

    private func drawEyes(_ r: NSRect, open: CGFloat, centers: [CGFloat], y: CGFloat) {
        let pupil = NSColor(calibratedWhite: 0.03, alpha: 1)
        for cx in centers {
            let ew = r.width * 0.115
            let eh = r.height * 0.105 * open
            let rect = NSRect(x: r.minX + r.width * cx - ew / 2, y: r.minY + r.height * y - eh / 2,
                              width: ew, height: eh)
            gold.setFill()
            NSBezierPath(ovalIn: rect).fill()
            let pw = r.width * 0.032
            pupil.setFill()
            NSBezierPath(ovalIn: NSRect(x: r.minX + r.width * cx - pw / 2, y: rect.minY + eh * 0.1,
                                        width: pw, height: eh * 0.8)).fill()
        }
    }

    /// Berjalan menyamping: kaki bergantian, badan bergoyang halus (gerakannya tenang, PRD bagian 4).
    private func drawWalk(_ r: NSRect) {
        let bob = sin(phase * 6) * 0.015
        let swing = sin(phase * 6)

        let sway = sin(phase * 3) * 0.04
        let tail = NSBezierPath()
        tail.move(to: pt(r, 0.20, 0.44 + bob))
        tail.curve(to: pt(r, 0.05 + sway, 0.76 + bob),
                   controlPoint1: pt(r, 0.10, 0.52),
                   controlPoint2: pt(r, 0.02 + sway, 0.62))
        tail.lineWidth = max(2.2, r.width * 0.05)
        tail.lineCapStyle = .round
        black.setStroke()
        tail.stroke()

        var legs: [NSBezierPath] = []
        for (index, x) in [0.24, 0.37, 0.60, 0.73].enumerated() {
            let lift = max(0, (index % 2 == 0 ? swing : -swing)) * 0.06
            legs.append(NSBezierPath(roundedRect: NSRect(x: r.minX + r.width * CGFloat(x),
                                                         y: r.minY + r.height * (0.06 + lift),
                                                         width: r.width * 0.08, height: r.height * 0.34),
                                     xRadius: r.width * 0.04, yRadius: r.width * 0.04))
        }
        paint(legs, r)

        paint([oval(r, 0.16, 0.30 + bob, 0.68, 0.34),
               oval(r, 0.66, 0.42 + bob, 0.30, 0.32),
               tri(r, (0.72, 0.66 + bob), (0.76, 0.86 + bob), (0.84, 0.70 + bob)),
               tri(r, (0.88, 0.66 + bob), (0.92, 0.84 + bob), (0.94, 0.66 + bob))], r)

        if blink > 0.35 {
            gold.setFill()
            NSBezierPath(ovalIn: NSRect(x: r.minX + r.width * 0.855, y: r.minY + r.height * (0.56 + bob),
                                        width: r.width * 0.055, height: r.height * 0.06)).fill()
        }
        NSColor(calibratedWhite: 0.32, alpha: 1).setFill()
        tri(r, (0.93, 0.50 + bob), (0.955, 0.50 + bob), (0.95, 0.47 + bob)).fill()
    }

    /// Tidur menggulung: mata terpejam, ekor melingkar, "z" naik pelan.
    private func drawSleep(_ r: NSRect) {
        let tail = NSBezierPath()
        tail.move(to: pt(r, 0.82, 0.26))
        tail.curve(to: pt(r, 0.36, 0.14),
                   controlPoint1: pt(r, 0.72, 0.04),
                   controlPoint2: pt(r, 0.50, 0.04))
        tail.lineWidth = max(2.5, r.width * 0.055)
        tail.lineCapStyle = .round
        black.setStroke()
        tail.stroke()

        paint([oval(r, 0.14, 0.10, 0.72, 0.50),
               oval(r, 0.22, 0.32, 0.34, 0.34),
               tri(r, (0.26, 0.58), (0.22, 0.80), (0.36, 0.66)),
               tri(r, (0.52, 0.58), (0.56, 0.80), (0.42, 0.66))], r)

        gold.setStroke()
        for cx in [0.32, 0.44] {
            let arc = NSBezierPath()
            arc.move(to: pt(r, cx - 0.035, 0.50))
            arc.curve(to: pt(r, cx + 0.035, 0.50),
                      controlPoint1: pt(r, cx - 0.015, 0.465),
                      controlPoint2: pt(r, cx + 0.015, 0.465))
            arc.lineWidth = max(1.2, r.width * 0.018)
            arc.lineCapStyle = .round
            arc.stroke()
        }

        let drift = (phase * 0.35).truncatingRemainder(dividingBy: 1.0)
        let zAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: max(8, r.width * 0.10), weight: .semibold),
            .foregroundColor: NSColor(calibratedWhite: 0.9, alpha: 0.9 * (1 - drift))
        ]
        ("z" as NSString).draw(at: pt(r, 0.66 + drift * 0.12, 0.66 + drift * 0.18), withAttributes: zAttrs)
    }

    override func mouseDown(with event: NSEvent) {
        dragAnchor = event.locationInWindow
        dragged = false
    }

    override func mouseDragged(with event: NSEvent) {
        guard let anchor = dragAnchor, let window = window else { return }
        window.setFrameOrigin(NSPoint(x: window.frame.origin.x + event.locationInWindow.x - anchor.x,
                                      y: window.frame.origin.y + event.locationInWindow.y - anchor.y))
        dragAnchor = event.locationInWindow
        dragged = true
    }

    override func mouseUp(with event: NSEvent) {
        dragAnchor = nil
        if dragged { onDragEnd?() } else { onClick?() }
    }
}
