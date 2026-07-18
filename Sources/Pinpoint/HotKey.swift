import AppKit
import Carbon.HIToolbox

/// Thin wrapper over Carbon's RegisterEventHotKey. Works globally without the
/// Accessibility permission (unlike a CGEvent tap). The Carbon handler is a bare
/// C function pointer, so we route back to instances through a static registry.
final class HotKey {
    // Carbon modifier masks
    static let cmdKey_: UInt32     = 256
    static let shiftKey_: UInt32   = 512
    static let optionKey_: UInt32  = 2048
    static let controlKey_: UInt32 = 4096
    // Key codes
    static let pKey: UInt32 = 35   // kVK_ANSI_P

    /// Default capture chord: ⌃⌥⌘P — three modifiers, so it never fires while typing.
    static let captureChord: UInt32 = controlKey_ | optionKey_ | cmdKey_

    private var ref: EventHotKeyRef?
    private let id: UInt32
    private let callback: () -> Void

    private static var registry: [UInt32: HotKey] = [:]
    private static var nextID: UInt32 = 1
    private static var handlerInstalled = false

    init(keyCode: UInt32, modifiers: UInt32, callback: @escaping () -> Void) {
        self.callback = callback
        self.id = HotKey.nextID
        HotKey.nextID += 1
        HotKey.registry[id] = self
        HotKey.installHandlerIfNeeded()

        let hotKeyID = EventHotKeyID(signature: OSType(0x50494E50), id: id) // 'PINP'
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &ref)
    }

    deinit {
        if let ref { UnregisterEventHotKey(ref) }
        HotKey.registry[id] = nil
    }

    private static func installHandlerIfNeeded() {
        guard !handlerInstalled else { return }
        handlerInstalled = true
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { (_, event, _) -> OSStatus in
            var hkID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            if let hk = HotKey.registry[hkID.id] {
                DispatchQueue.main.async { hk.callback() }
            }
            return noErr
        }, 1, &spec, nil, nil)
    }
}
