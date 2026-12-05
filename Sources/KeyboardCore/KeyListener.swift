import CoreGraphics
import Foundation

/// System-wide, listen-only keyboard observer. It cannot alter or block typing,
/// and reports only key codes, which are never stored or logged.
/// Requires the Input Monitoring permission. Use from the main thread only.
public final class KeyListener {
    public var onKey: ((_ code: UInt16, _ phase: KeyPhase) -> Void)?
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?

    public init() {}

    public static var hasPermission: Bool { CGPreflightListenEventAccess() }
    @discardableResult
    public static func requestPermission() -> Bool { CGRequestListenEventAccess() }

    public var isRunning: Bool { tap != nil }

    /// Returns false if macOS refused the tap (permission missing).
    public func start() -> Bool {
        if tap != nil { return true }
        let types: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            Unmanaged<KeyListener>.fromOpaque(context!).takeUnretainedValue().handle(type, event)
            return Unmanaged.passUnretained(event)
        }
        guard let newTap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
            eventsOfInterest: mask, callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        else { return false }
        tap = newTap
        source = CFMachPortCreateRunLoopSource(nil, newTap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: newTap, enable: true)
        return true
    }

    public func stop() {
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        CFMachPortInvalidate(tap)
        self.tap = nil
        source = nil
    }

    private func handle(_ type: CGEventType, _ event: CGEvent) {
        // macOS disables slow or interrupted taps; turn it back on.
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return
        }
        let code = UInt16(event.getIntegerValueField(.keyboardEventKeycode))
        switch type {
        case .keyDown:
            // Holding a key should not machine-gun the sound.
            if event.getIntegerValueField(.keyboardEventAutorepeat) == 0 { onKey?(code, .down) }
        case .keyUp:
            onKey?(code, .up)
        case .flagsChanged:
            if let phase = Self.modifierPhase(code: code, flags: event.flags.rawValue) { onKey?(code, phase) }
        default:
            break
        }
    }

    /// Modifiers arrive as "flags changed", so press/release is read from the
    /// per-side device bits (left and right are tracked independently).
    public static func modifierPhase(code: UInt16, flags: UInt64) -> KeyPhase? {
        let bit: UInt64
        switch code {
        case 59: bit = 0x0000_0001  // left control
        case 56: bit = 0x0000_0002  // left shift
        case 60: bit = 0x0000_0004  // right shift
        case 55: bit = 0x0000_0008  // left command
        case 54: bit = 0x0000_0010  // right command
        case 58: bit = 0x0000_0020  // left option
        case 61: bit = 0x0000_0040  // right option
        case 62: bit = 0x0000_2000  // right control
        case 63: bit = CGEventFlags.maskSecondaryFn.rawValue
        case 57: return .down       // caps lock toggles: one event per press
        default: return nil
        }
        return flags & bit != 0 ? .down : .up
    }
}
