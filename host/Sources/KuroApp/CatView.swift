import AppKit

/// Kucing hitam K01: siluet + mata kuning, keadaan menentukan postur, label status di bawah.
final class CatView: NSView {
    private let state: KuroState
    private var dragAnchor: NSPoint?
    private var dragged = false

    var onClick: (() -> Void)?
    var onDragEnd: (() -> Void)?

    init(frame: NSRect, state: KuroState) {
        self.state = state
        super.init(frame: frame)
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("tidak dipakai") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// Bentuk kucing dalam koordinat ternormalisasi 0..1; dipakai untuk menggambar dan hitTest.
    private func silhouette(in rect: NSRect) -> NSBezierPath {
        let w = rect.width, h = rect.height
        let path = NSBezierPath()
        path.appendOval(in: NSRect(x: rect.minX + w * 0.20, y: rect.minY + h * 0.16,
                                   width: w * 0.60, height: h * 0.52))
        path.appendOval(in: NSRect(x: rect.minX + w * 0.27, y: rect.minY + h * 0.50,
                                   width: w * 0.46, height: h * 0.34))

        let leftEar = NSBezierPath()
        leftEar.move(to: NSPoint(x: rect.minX + w * 0.30, y: rect.minY + h * 0.78))
        leftEar.line(to: NSPoint(x: rect.minX + w * 0.33, y: rect.minY + h * 0.94))
        leftEar.line(to: NSPoint(x: rect.minX + w * 0.45, y: rect.minY + h * 0.84))
        leftEar.close()
        path.append(leftEar)

        let rightEar = NSBezierPath()
        rightEar.move(to: NSPoint(x: rect.minX + w * 0.70, y: rect.minY + h * 0.78))
        rightEar.line(to: NSPoint(x: rect.minX + w * 0.67, y: rect.minY + h * 0.94))
        rightEar.line(to: NSPoint(x: rect.minX + w * 0.55, y: rect.minY + h * 0.84))
        rightEar.close()
        path.append(rightEar)

        let tail = NSBezierPath()
        tail.move(to: NSPoint(x: rect.minX + w * 0.78, y: rect.minY + h * 0.24))
        tail.curve(to: NSPoint(x: rect.minX + w * 0.96, y: rect.minY + h * 0.50),
                   controlPoint1: NSPoint(x: rect.minX + w * 0.96, y: rect.minY + h * 0.20),
                   controlPoint2: NSPoint(x: rect.minX + w * 0.99, y: rect.minY + h * 0.38))
        tail.lineWidth = max(3, w * 0.075)
        tail.lineCapStyle = .round
        path.append(tail)
        return path
    }

    override func draw(_ dirtyRect: NSRect) {
        let path = silhouette(in: bounds)
        NSColor(calibratedWhite: 0.06, alpha: 1).setFill()
        path.fill()
        NSColor(calibratedWhite: 0.55, alpha: 0.9).setStroke()
        path.lineWidth = 1
        path.stroke()

        let asleep = state.recording != .active
        let eyeColor = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.16, alpha: 1)
        let w = bounds.width, h = bounds.height
        for cx in [0.40, 0.60] {
            let eye = NSRect(x: bounds.minX + w * (cx - 0.045), y: bounds.minY + h * 0.64,
                             width: w * 0.09, height: h * 0.075)
            if asleep {
                let lid = NSBezierPath()
                lid.move(to: NSPoint(x: eye.minX, y: eye.midY))
                lid.curve(to: NSPoint(x: eye.maxX, y: eye.midY),
                          controlPoint1: NSPoint(x: eye.minX + eye.width * 0.3, y: eye.minY),
                          controlPoint2: NSPoint(x: eye.minX + eye.width * 0.7, y: eye.minY))
                lid.lineWidth = max(1.2, w * 0.018)
                lid.lineCapStyle = .round
                eyeColor.setStroke()
                lid.stroke()
            } else {
                eyeColor.setFill()
                eye.fill()
            }
        }

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: max(8, w * 0.11)),
            .foregroundColor: NSColor(calibratedWhite: 0.15, alpha: 1)
        ]
        (state.statusText as NSString).draw(at: NSPoint(x: bounds.minX + w * 0.02, y: bounds.minY + h * 0.01),
                                            withAttributes: attrs)
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let local = convert(point, from: superview)
        return silhouette(in: bounds).contains(local) ? self : nil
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
