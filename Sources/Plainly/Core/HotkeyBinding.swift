import AppKit
import Carbon.HIToolbox

/// A user-configurable ⌘/⌥/⌃/⇧ + key combo for the global paste-plain hotkey.
struct HotkeyBinding: Equatable {
    /// Virtual key code as returned by `NSEvent.keyCode` (e.g. `kVK_ANSI_V = 9`).
    let keyCode: UInt32
    /// Carbon modifier bitfield (`cmdKey | shiftKey | ...`).
    let carbonModifiers: UInt32

    static let `default` = HotkeyBinding(
        keyCode: UInt32(kVK_ANSI_V),
        carbonModifiers: UInt32(cmdKey | shiftKey)
    )

    // MARK: - Persistence

    private static let keyCodeDefaultsKey = "PlainlyHotkeyKeyCode"
    private static let modsDefaultsKey = "PlainlyHotkeyCarbonModifiers"

    static func load() -> HotkeyBinding {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: keyCodeDefaultsKey) != nil else {
            return .default
        }
        let key = UInt32(defaults.integer(forKey: keyCodeDefaultsKey))
        let mods = UInt32(defaults.integer(forKey: modsDefaultsKey))
        return HotkeyBinding(keyCode: key, carbonModifiers: mods)
    }

    func save() {
        let defaults = UserDefaults.standard
        defaults.set(Int(keyCode), forKey: Self.keyCodeDefaultsKey)
        defaults.set(Int(carbonModifiers), forKey: Self.modsDefaultsKey)
    }

    // MARK: - Conversion from NSEvent

    /// Build a binding from an `NSEvent.keyDown` captured by the recorder UI.
    /// Returns `nil` if the event has no non-shift modifiers set (we refuse
    /// plain letters to avoid capturing normal typing).
    static func from(event: NSEvent) -> HotkeyBinding? {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var carbon: UInt32 = 0
        if flags.contains(.command)   { carbon |= UInt32(cmdKey) }
        if flags.contains(.option)    { carbon |= UInt32(optionKey) }
        if flags.contains(.control)   { carbon |= UInt32(controlKey) }
        if flags.contains(.shift)     { carbon |= UInt32(shiftKey) }

        // Require at least one of ⌘/⌥/⌃ — a shift-only shortcut is
        // indistinguishable from normal shift-letter typing.
        let nonShift = carbon & ~UInt32(shiftKey)
        guard nonShift != 0 else { return nil }

        return HotkeyBinding(
            keyCode: UInt32(event.keyCode),
            carbonModifiers: carbon
        )
    }

    // MARK: - Display

    /// Human-readable form like "⇧⌘V".
    var displayString: String {
        var parts = ""
        if carbonModifiers & UInt32(controlKey) != 0 { parts += "⌃" }
        if carbonModifiers & UInt32(optionKey)  != 0 { parts += "⌥" }
        if carbonModifiers & UInt32(shiftKey)   != 0 { parts += "⇧" }
        if carbonModifiers & UInt32(cmdKey)     != 0 { parts += "⌘" }
        parts += Self.keyName(for: keyCode)
        return parts
    }

    private static func keyName(for keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_Space: return "Space"
        case kVK_Return: return "↩"
        case kVK_Tab: return "⇥"
        case kVK_Escape: return "⎋"
        case kVK_Delete: return "⌫"
        case kVK_ANSI_Comma: return ","
        case kVK_ANSI_Period: return "."
        case kVK_ANSI_Slash: return "/"
        case kVK_ANSI_Semicolon: return ";"
        case kVK_ANSI_Quote: return "'"
        case kVK_ANSI_LeftBracket: return "["
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_Backslash: return "\\"
        case kVK_ANSI_Minus: return "-"
        case kVK_ANSI_Equal: return "="
        case kVK_ANSI_Grave: return "`"
        default: return "Key\(keyCode)"
        }
    }
}
