import AppKit

/// Panel kucing: borderless, tidak pernah menjadi key, tidak merebut fokus saat diam (PRD bagian 4).
final class CatWindow: NSPanel {
    init(state: KuroState) {
        let size = state.catSize
        super.init(contentRect: NSRect(x: 0, y: 0, width: size, height: size),
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: false)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        hidesOnDeactivate = false
        isMovableByWindowBackground = false
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Penempatan kucing: sudut kanan bawah 16 pt, tempel ke sudut terdekat, ingat per layar.
final class CatController {
    private let state: KuroState
    let window: CatWindow
    private let view: CatView
    var onOpenPanel: (() -> Void)?

    init(state: KuroState) {
        self.state = state
        let size = state.catSize
        window = CatWindow(state: state)
        view = CatView(frame: NSRect(x: 0, y: 0, width: size, height: size), state: state)
        window.contentView = view
        view.onClick = { [weak self] in self?.onOpenPanel?() }
        view.onDragEnd = { [weak self] in self?.snapAndRemember() }
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
    }

    func place() {
        guard let screen = NSScreen.main else { return }
        let size = state.catSize
        let key = CatController.screenKey(screen)
        if let saved = state.catPositions[key], saved.count == 2 {
            let point = NSPoint(x: saved[0], y: saved[1])
            let rect = NSRect(x: point.x, y: point.y, width: size, height: size)
            if screen.visibleFrame.intersects(rect) {
                window.setFrameOrigin(point)
                return
            }
        }
        // Bawaan: sudut kanan bawah, 16 pt dari tepi area yang bebas Dock.
        window.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - size - 16,
                                      y: screen.visibleFrame.minY + 16))
    }

    func refresh() { view.needsDisplay = true }

    @objc private func screensChanged() { keepVisible() }

    private func snapAndRemember() {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = window.frame.size
        let x = (window.frame.midX < visible.midX) ? visible.minX + 16 : visible.maxX - size.width - 16
        let y = (window.frame.midY < visible.midY) ? visible.minY + 16 : visible.maxY - size.height - 16
        window.setFrameOrigin(NSPoint(x: x, y: y))
        state.rememberCatPosition(window.frame.origin, screen: screen)
    }

    private func keepVisible() {
        let visibleAnywhere = NSScreen.screens.contains { $0.visibleFrame.intersects(window.frame) }
        if !visibleAnywhere, let main = NSScreen.main {
            window.setFrameOrigin(NSPoint(x: main.visibleFrame.maxX - window.frame.width - 16,
                                          y: main.visibleFrame.minY + 16))
        }
    }

    private static func screenKey(_ screen: NSScreen) -> String {
        if let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] {
            return "\(number)"
        }
        return "utama"
    }
}
