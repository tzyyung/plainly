import AppKit

/// Simulates a ⌘V key press on the frontmost application by delegating to
/// System Events via AppleScript.
///
/// We tried `CGEvent.post` with `.cgAnnotatedSessionEventTap` and
/// `.cghidEventTap` for an ad-hoc signed app, but on macOS 14/15 the
/// frontmost application silently ignores events posted by an ad-hoc
/// process — even with Accessibility permission granted. System Events
/// (`com.apple.systemevents`) is an Apple-bundled helper that has the
/// privilege to post synthetic keystrokes on our behalf, and the target
/// app trusts its events.
///
/// Requires:
/// - `NSAppleEventsUsageDescription` in Info.plist
/// - One-time user approval of the automation prompt (the first time
///   Plainly tries to send an Apple event to System Events)
enum KeySimulator {
    private static let script: NSAppleScript? = {
        NSAppleScript(source: #"tell application "System Events" to keystroke "v" using command down"#)
    }()

    static func pressCmdV() {
        guard let script else {
            NSLog("Plainly: NSAppleScript construction failed")
            return
        }

        NSLog("Plainly: executing System Events keystroke v")
        var error: NSDictionary?
        script.executeAndReturnError(&error)
        if let error {
            NSLog("Plainly: AppleScript error: \(error)")
        } else {
            NSLog("Plainly: AppleScript keystroke dispatched")
        }
    }
}
