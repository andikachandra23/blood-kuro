import AppKit
import Carbon

/// Pintasan global lewat Carbon RegisterEventHotKey: tidak butuh Accessibility atau Input Monitoring
/// (keduanya dilarang PRD untuk P0). Konflik dideteksi dari status pendaftaran.
final class HotKeys {
    private var refs: [EventHotKeyRef] = []
    private static var handlers: [UInt32: () -> Void] = [:]

    private static let callback: EventHandlerUPP = { _, event, _ -> OSStatus in
        var hotKeyID = EventHotKeyID()
        let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                       EventParamType(typeEventHotKeyID), nil,
                                       MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
        if status == noErr {
            let id = hotKeyID.id
            DispatchQueue.main.async { handlers[id]?() }
        }
        return noErr
    }

    init() {
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), HotKeys.callback, 1, &type, nil, nil)
    }

    /// Mendaftarkan satu pintasan. Mengembalikan false bila bentrok dengan aplikasi lain.
    @discardableResult
    func register(id: UInt32, key: UInt32, modifiers: UInt32, action: @escaping () -> Void) -> Bool {
        var ref: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(0x4B55524F), id: id)
        let status = RegisterEventHotKey(key, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
        if status != noErr { return false }
        if let ref = ref { refs.append(ref) }
        HotKeys.handlers[id] = action
        return true
    }

    func unregisterAll() {
        for ref in refs { UnregisterEventHotKey(ref) }
        refs.removeAll()
        HotKeys.handlers.removeAll()
    }
}
