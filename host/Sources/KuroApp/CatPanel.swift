import AppKit

/// Panel kucing: borderless, tidak pernah menjadi key, tidak merebut fokus saat diam.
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

/// Menggerakkan dan menganimasikan kucing: berjalan pelan di tepi bawah area kerja saat mencatat,
/// duduk beristirahat, dan tidur menggulung saat mati atau dijeda.
final class CatController {
    private let state: KuroState
    let window: CatWindow
    private let view: CatView
    var onOpenPanel: (() -> Void)?

    private var timer: Timer?
    private var targetX: CGFloat?
    private var restingUntil: Date?
    private var facing: CGFloat = 1
    private var tickCount = 0

    /// Kecepatan jalan tenang, pt per detik.
    private let walkSpeed: CGFloat = 24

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
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in self?.tick() }
    }

    deinit { timer?.invalidate() }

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
        window.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - size - 16,
                                      y: screen.visibleFrame.minY + 16))
    }

    func refresh() {
        if state.recording == .active {
            view.pose = targetX == nil ? CatPose.sit : CatPose.walk
        } else {
            view.pose = CatPose.sleep
        }
        view.needsDisplay = true
    }

    /// Satu langkah: 20 fps saat berjalan, 5 fps saat tidur supaya CPU tetap kecil (PRD bagian 12).
    private func tick() {
        tickCount += 1
        switch state.recording {
        case .active:
            view.facing = facing
            view.advance(0.05)
            stepWalk(dt: 0.05)
        case .paused, .off:
            view.pose = .sleep
            view.closeEyes()
            if tickCount % 4 == 0 {
                view.facing = 1
                view.advance(0.2)
            }
        }
    }

    private func stepWalk(dt: CGFloat) {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = window.frame.size
        let bottomY = visible.minY + 16

        if let until = restingUntil, until > Date() {
            view.pose = .sit
            if abs(window.frame.origin.y - bottomY) > 1 {
                window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: bottomY))
            }
            return
        }

        guard let target = targetX else {
            let span = visible.maxX - size.width - 16 - (visible.minX + 16)
            targetX = visible.minX + 16 + CGFloat.random(in: 0..<max(span, 1))
            restingUntil = nil
            return
        }

        let current = window.frame.origin.x
        let delta = target - current
        if abs(delta) < 1 {
            targetX = nil
            restingUntil = Date().addingTimeInterval(CGFloat.random(in: 2.5...7.0))
            view.pose = .sit
            return
        }
        facing = delta > 0 ? 1 : -1
        let step = min(abs(delta), walkSpeed * dt)
        window.setFrameOrigin(NSPoint(x: current + (delta > 0 ? step : -step), y: bottomY))
        view.pose = .walk
    }

    @objc private func screensChanged() { keepVisible() }

    private func snapAndRemember() {
        guard let screen = window.screen ?? NSScreen.main else { return }
        let visible = screen.visibleFrame
        let size = window.frame.size
        let x = (window.frame.midX < visible.midX) ? visible.minX + 16 : visible.maxX - size.width - 16
        let y = (window.frame.midY < visible.midY) ? visible.minY + 16 : visible.maxY - size.height - 16
        window.setFrameOrigin(NSPoint(x: x, y: y))
        state.rememberCatPosition(window.frame.origin, screen: screen)
        targetX = nil
        restingUntil = Date().addingTimeInterval(8)
    }

    private func keepVisible() {
        let visibleAnywhere = NSScreen.screens.contains { $0.visibleFrame.intersects(window.frame) }
        if !visibleAnywhere, let main = NSScreen.main {
            window.setFrameOrigin(NSPoint(x: main.visibleFrame.maxX - window.frame.width - 16,
                                          y: main.visibleFrame.minY + 16))
            targetX = nil
        }
    }

    private static func screenKey(_ screen: NSScreen) -> String {
        if let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] {
            return "\(number)"
        }
        return "utama"
    }
}
