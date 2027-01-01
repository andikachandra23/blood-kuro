import AppKit
import CoreGraphics

/// K03 awal: aplikasi terdepan yang diizinkan beserta waktunya. Teks layar (OCR) menyusul.
/// Aplikasi yang tidak diizinkan tidak pernah dicatat identitasnya (PRD bagian 6).
final class ActivityCapture {
    private let state: KuroState
    private let store: Store
    private var currentID: Int64?
    private var currentBundle: String?
    private var idleSince: Date?
    private var timer: Timer?
    private var observer: NSObjectProtocol?

    /// Ambang tidak aktif: 5 menit tanpa input (PRD bagian 6). Dapat ditimpa lewat
    /// `defaults write id.kuro.desktop idleLimitSeconds` untuk pengujian.
    private let idleLimit: Double = {
        let override = UserDefaults.standard.double(forKey: "idleLimitSeconds")
        return override > 0 ? override : 300
    }()

    init(state: KuroState, store: Store) {
        self.state = state
        self.store = store
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] note in
                guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
                self?.frontAppChanged(app)
            }
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.tick() }
        stateChanged()
    }

    /// Dipanggil saat keadaan pencatatan berubah dari menu atau panel.
    func stateChanged() {
        if state.recording == .active {
            if let app = NSWorkspace.shared.frontmostApplication { frontAppChanged(app) }
        } else {
            closeCurrent()
        }
    }

    deinit {
        timer?.invalidate()
        if let observer = observer { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
    }

    /// Detik sejak input terakhir pengguna. `kCGAnyInputEventType` (0xFFFFFFFF) tidak bisa dibuat
    /// lewat CGEventType(rawValue:) di Swift, jadi ambil minimum lintas tipe input yang nyata.
    private func idleSeconds() -> Double {
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged, .mouseMoved, .leftMouseDown,
                                    .leftMouseUp, .rightMouseDown, .rightMouseUp, .scrollWheel,
                                    .leftMouseDragged, .otherMouseDown]
        var minimum = Double.greatestFiniteMagnitude
        for type in types {
            let seconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: type)
            if seconds < minimum { minimum = seconds }
        }
        return minimum
    }

    private func tick() {
        guard state.recording == .active else {
            closeCurrent()
            return
        }
        if idleSeconds() > idleLimit {
            closeCurrent()
            if idleSince == nil { idleSince = Date() }
            return
        }
        idleSince = nil
        if currentID == nil, let app = NSWorkspace.shared.frontmostApplication {
            frontAppChanged(app)
        }
    }

    private func frontAppChanged(_ app: NSRunningApplication) {
        guard state.recording == .active else {
            closeCurrent()
            return
        }
        guard let bundle = app.bundleIdentifier, state.permissions.allows(bundle) else {
            closeCurrent()
            return
        }
        if currentBundle == bundle { return }
        closeCurrent()
        currentBundle = bundle
        currentID = store.openActivity(bundle: bundle, name: app.localizedName ?? bundle)
    }

    private func closeCurrent() {
        guard let id = currentID else { return }
        store.closeActivity(id: id)
        currentID = nil
        currentBundle = nil
    }
}
