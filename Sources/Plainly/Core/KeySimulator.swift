import AppKit
import Carbon.HIToolbox

/// Posts a synthetic ⌘V keystroke so the frontmost application pastes
/// whatever Plainly just put on the clipboard.
///
/// Requires Accessibility permission. A stable signing identity (see
/// setup-cert.sh) is also required — ad-hoc signed binaries can post
/// events to the session tap, but macOS 14/15 won't grant them a
/// persistent Accessibility entitlement, so the grant evaporates on
/// every rebuild.
enum KeySimulator {
    private static let vKeyCode: CGKeyCode = CGKeyCode(kVK_ANSI_V)

    static func pressCmdV() {
        NSLog("Plainly: posting synthetic ⌘V via CGEvent")
        let source = CGEventSource(stateID: .combinedSessionState)
        source?.setLocalEventsFilterDuringSuppressionState(
            [.permitLocalMouseEvents, .permitSystemDefinedEvents],
            state: .eventSuppressionStateSuppressionInterval
        )

        let down = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true)
        down?.flags = .maskCommand
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false)
        up?.flags = .maskCommand

        down?.post(tap: .cgAnnotatedSessionEventTap)
        up?.post(tap: .cgAnnotatedSessionEventTap)
    }
}
