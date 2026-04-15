import AppKit
import Carbon.HIToolbox

/// Simulates a ⌘V key press on the frontmost application.
///
/// Ported from Maccy's `Clipboard.paste()`:
/// https://github.com/p0deje/Maccy/blob/master/Maccy/Clipboard.swift
/// which itself is based on Clipy's PasteService.
enum KeySimulator {
    static func pressCmdV() {
        // The `0x8` flag below is critical: it marks that a left/right modifier
        // key has been pressed. Without it, some applications won't receive the
        // synthetic paste event. See https://github.com/TermiT/Flycut/pull/18.
        let cmdFlag = CGEventFlags(rawValue: UInt64(CGEventFlags.maskCommand.rawValue) | 0x0000_0008)
        let vCode = CGKeyCode(kVK_ANSI_V)

        let source = CGEventSource(stateID: .combinedSessionState)
        // Prevent the user's real key events from leaking through while we
        // post our synthetic events.
        source?.setLocalEventsFilterDuringSuppressionState(
            [.permitLocalMouseEvents, .permitSystemDefinedEvents],
            state: .eventSuppressionStateSuppressionInterval
        )

        let keyVDown = CGEvent(keyboardEventSource: source, virtualKey: vCode, keyDown: true)
        let keyVUp = CGEvent(keyboardEventSource: source, virtualKey: vCode, keyDown: false)
        keyVDown?.flags = cmdFlag
        keyVUp?.flags = cmdFlag
        keyVDown?.post(tap: .cgSessionEventTap)
        keyVUp?.post(tap: .cgSessionEventTap)
    }
}
