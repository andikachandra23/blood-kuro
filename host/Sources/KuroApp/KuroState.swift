import AppKit

/// Keadaan pencatatan. `paused` tidak pernah kembali ke `active` lewat pintasan jeda (PRD bagian 4).
enum RecordingState: String {
    case off, active, paused
}

/// Sumber aplikasi yang boleh dibaca. Daftar awal kosong: semua aplikasi dikecualikan (PRD bagian 5).
struct Permissions {
    var apps: [String] = []
    func allows(_ bundleID: String) -> Bool { apps.contains(bundleID) }
}

/// Keadaan aplikasi untuk M1. Basis data terenkripsi menyusul di M2; di sini cukup UserDefaults.
final class KuroState {
    static let shared = KuroState()
    private let defaults = UserDefaults.standard

    private(set) var recording: RecordingState = .off
    private(set) var pausedUntil: Date?
    private(set) var permissions = Permissions()
    var aiConsent = false { didSet { defaults.set(aiConsent, forKey: "aiConsent") } }
    var aiSendEnabled = false { didSet { defaults.set(aiSendEnabled, forKey: "aiSendEnabled") } }
    var catSize: CGFloat = 140 { didSet { defaults.set(Double(catSize), forKey: "catSize") } }
    private(set) var catPositions: [String: [Double]] = [:]

    private init() {
        if let raw = defaults.string(forKey: "recording"), let saved = RecordingState(rawValue: raw) {
            recording = saved
        }
        pausedUntil = defaults.object(forKey: "pausedUntil") as? Date
        permissions.apps = defaults.stringArray(forKey: "allowedApps") ?? []
        aiConsent = defaults.bool(forKey: "aiConsent")
        aiSendEnabled = defaults.bool(forKey: "aiSendEnabled")
        let size = defaults.double(forKey: "catSize")
        if size >= 96 && size <= 220 { catSize = CGFloat(size) }
        catPositions = (defaults.dictionary(forKey: "catPosition") as? [String: [Double]]) ?? [:]
    }

    func start() {
        recording = .active
        pausedUntil = nil
        persist()
    }

    func pause(until: Date?) {
        guard recording == .active else { return }
        recording = .paused
        pausedUntil = until
        persist()
    }

    /// Hanya mengembalikan pencatatan; pintasan jeda tidak boleh memanggil ini.
    func resume() {
        guard recording == .paused else { return }
        recording = .active
        pausedUntil = nil
        persist()
    }

    func stop() {
        recording = .off
        pausedUntil = nil
        persist()
    }

    func allow(_ bundleID: String) {
        guard !permissions.apps.contains(bundleID) else { return }
        permissions.apps.append(bundleID)
        defaults.set(permissions.apps, forKey: "allowedApps")
    }

    func deny(_ bundleID: String) {
        permissions.apps.removeAll { $0 == bundleID }
        defaults.set(permissions.apps, forKey: "allowedApps")
    }

    /// Teks status untuk menu bar dan kucing (PRD bagian 4).
    var statusText: String {
        switch recording {
        case .off: return "Mati"
        case .active: return "Aktivitas"
        case .paused:
            guard let until = pausedUntil else { return "Jeda" }
            let formatter = DateFormatter()
            formatter.dateFormat = "HH.mm"
            return "Jeda sampai \(formatter.string(from: until))"
        }
    }

    func rememberCatPosition(_ point: NSPoint, screen: NSScreen) {
        let key = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")].map { "\($0)" } ?? "utama"
        catPositions[key] = [Double(point.x), Double(point.y)]
        defaults.set(catPositions, forKey: "catPosition")
    }

    private func persist() {
        defaults.set(recording.rawValue, forKey: "recording")
        defaults.set(pausedUntil, forKey: "pausedUntil")
    }
}
