import AppKit
import Carbon
import TerminalCore

@MainActor public final class HotKeyRegistrar: ShortcutRegistering {
    public var onPress: (() -> Void)?
    private var hotKey: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    private var registered: Shortcut?
    private let signature: OSType = 0x4D425450 // MBTP

    public init() {}

    public func replace(with shortcut: Shortcut) throws {
        guard shortcut.isValid else { throw ShortcutError.invalid }
        if registered == shortcut && hotKey != nil { return }
        try installHandlerIfNeeded()
        var candidate: EventHotKeyRef?
        let status = RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers,
            EventHotKeyID(signature: signature, id: 1), GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &candidate
        )
        guard status == noErr, let candidate else { throw ShortcutError.registration(status) }
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = candidate
        registered = shortcut
    }

    private func installHandlerIfNeeded() throws {
        guard eventHandler == nil else { return }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            guard let event, let context else { return OSStatus(eventNotHandledErr) }
            var identifier = EventHotKeyID()
            let status = GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                          EventParamType(typeEventHotKeyID), nil,
                                          MemoryLayout<EventHotKeyID>.size, nil, &identifier)
            guard status == noErr, identifier.signature == 0x4D425450, identifier.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            // Carbon dispatches application events on the main event loop.
            MainActor.assumeIsolated {
                Unmanaged<HotKeyRegistrar>.fromOpaque(context).takeUnretainedValue().onPress?()
            }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &eventHandler)
        guard status == noErr else { throw ShortcutError.registration(status) }
    }

    public func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let eventHandler { RemoveEventHandler(eventHandler) }
        hotKey = nil
        eventHandler = nil
        registered = nil
    }
}
