import AppKit
import Carbon

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let state = KuroState.shared
    private var statusItem: NSStatusItem?
    private var cat: CatController?
    private var panel: KuroPanel?
    private var hotKeys: HotKeys?
    private var pauseTimer: Timer?
    private var capture: ActivityCapture?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let panel = KuroPanel(state: state)
        panel.onStateChanged = { [weak self] in self?.refreshStatus() }
        self.panel = panel

        let cat = CatController(state: state)
        cat.onOpenPanel = { [weak self] in self?.togglePanel() }
        cat.place()
        cat.window.orderFrontRegardless()
        self.cat = cat

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.title = "Kuro"
        statusItem = item

        let keys = HotKeys()
        let toggleOK = keys.register(id: 1, key: UInt32(kVK_Space), modifiers: UInt32(optionKey)) { [weak self] in
            self?.togglePanel()
        }
        let pauseOK = keys.register(id: 2, key: UInt32(kVK_ANSI_P),
                                    modifiers: UInt32(optionKey) | UInt32(shiftKey)) { [weak self] in
            self?.pauseOnly()
        }
        hotKeys = keys
        if !toggleOK { NSLog("Kuro: pintasan Alt-Spasi bentrok, perlu pengganti") }
        if !pauseOK { NSLog("Kuro: pintasan Alt-Shift-P bentrok, perlu pengganti") }

        pauseTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.expireTimedPause()
        }
        capture = ActivityCapture(state: state, store: Store.shared)
        refreshStatus()
    }

    private func expireTimedPause() {
        guard state.recording == .paused, let until = state.pausedUntil, until <= Date() else { return }
        state.resume()
        refreshStatus()
    }

    /// Pintasan jeda: hanya menjeda, tidak pernah menyalakan pencatatan (PRD bagian 4).
    private func pauseOnly() {
        guard state.recording == .active else { return }
        state.pause(until: nil)
        refreshStatus()
    }

    private func togglePanel() {
        guard let panel = panel else { return }
        if panel.isVisible {
            panel.orderOut(nil)
            return
        }
        if let screen = cat?.window.screen ?? NSScreen.main, let catFrame = cat?.window.frame {
            panel.place(near: catFrame, screen: screen)
        }
        panel.refresh()
        panel.makeKeyAndOrderFront(nil)
    }

    private func refreshStatus() {
        capture?.stateChanged()
        cat?.refresh()
        panel?.refresh()
        statusItem?.button?.title = "Kuro"
        statusItem?.button?.toolTip = state.statusText

        let menu = NSMenu()
        let status = NSMenuItem(title: state.statusText, action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)
        menu.addItem(.separator())

        switch state.recording {
        case .off:
            menu.addItem(item("Mulai mencatat", #selector(startRecording)))
        case .active:
            menu.addItem(item("Jeda 15 menit", #selector(pause15)))
            menu.addItem(item("Jeda 1 jam", #selector(pause60)))
            menu.addItem(item("Jeda sampai dilanjutkan", #selector(pauseManual)))
        case .paused:
            menu.addItem(item("Lanjutkan", #selector(resumeRecording)))
        }
        menu.addItem(item("Hentikan", #selector(stopRecording)))
        menu.addItem(.separator())
        menu.addItem(item("Buka panel", #selector(openPanelAction)))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Keluar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    private func item(_ title: String, _ action: Selector) -> NSMenuItem {
        let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
        entry.target = self
        return entry
    }

    @objc private func startRecording() { state.start(); refreshStatus() }
    @objc private func pause15() { state.pause(until: Date().addingTimeInterval(15 * 60)); refreshStatus() }
    @objc private func pause60() { state.pause(until: Date().addingTimeInterval(60 * 60)); refreshStatus() }
    @objc private func pauseManual() { state.pause(until: nil); refreshStatus() }
    @objc private func resumeRecording() { state.resume(); refreshStatus() }
    @objc private func stopRecording() { state.stop(); refreshStatus() }
    @objc private func openPanelAction() { togglePanel() }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
