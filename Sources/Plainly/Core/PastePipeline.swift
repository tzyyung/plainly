import AppKit

/// Orchestrates the "paste as plain text while preserving the original clipboard"
/// dance. Called when the global hotkey fires.
enum PastePipeline {
    /// Delay between posting synthetic ⌘V and restoring the original
    /// clipboard. Must be long enough for the frontmost app to actually read
    /// the clipboard after our synthetic paste.
    private static let restoreDelay: TimeInterval = 0.20

    /// How often we poll for the user to release all modifier keys.
    private static let modifierPollInterval: TimeInterval = 0.01

    /// Max total time we'll wait for modifier release before giving up.
    private static let modifierPollTimeout: TimeInterval = 0.50

    static func run() {
        NSLog("Plainly: PastePipeline.run() start")
        let pasteboard = NSPasteboard.general

        // 1. Snapshot the entire current clipboard into memory.
        let snapshot = ClipboardSnapshot.capture(from: pasteboard)
        NSLog("Plainly: captured snapshot with \(snapshot.items.count) items, " +
              "original changeCount=\(snapshot.originalChangeCount)")
        for (idx, item) in snapshot.items.enumerated() {
            NSLog("Plainly:   item[\(idx)] types: \(Array(item.typeDataMap.keys).map { $0.rawValue })")
        }

        // 2. Extract a plain-text version.
        guard let plain = Self.extractPlainText(from: snapshot) else {
            NSLog("Plainly: no text content in clipboard, aborting")
            return
        }
        NSLog("Plainly: extracted plain text (len=\(plain.count)): \(plain.prefix(60))")

        // 3. Overwrite the pasteboard with only the plain-text string.
        pasteboard.clearContents()
        let writeOK = pasteboard.setString(plain, forType: .string)
        let expectedChangeCount = pasteboard.changeCount
        NSLog("Plainly: wrote plain text to pasteboard ok=\(writeOK) newChangeCount=\(expectedChangeCount)")

        // 4. Wait until the user has physically released all modifier keys,
        //    then fire synthetic ⌘V. Without this, the frontmost app sees
        //    our synthetic ⌘V combined with the real Shift key still being
        //    held, and treats it as ⇧⌘V.
        waitForNoModifiers { fireImmediately in
            NSLog("Plainly: firing KeySimulator.pressCmdV() (immediate=\(fireImmediately))")
            KeySimulator.pressCmdV()

            DispatchQueue.main.asyncAfter(deadline: .now() + Self.restoreDelay) {
                NSLog("Plainly: restoring original clipboard")
                snapshot.restore(to: pasteboard, onlyIfChangeCountIs: expectedChangeCount)
            }
        }
    }

    /// Polls `NSEvent.modifierFlags` until all modifier bits are clear, then
    /// calls `action`. Gives up after `modifierPollTimeout` and calls `action`
    /// anyway (passing `false` for `fireImmediately` in that case).
    private static func waitForNoModifiers(action: @escaping (_ fireImmediately: Bool) -> Void) {
        let deadline = Date().addingTimeInterval(modifierPollTimeout)

        func check() {
            let flags = NSEvent.modifierFlags.intersection(
                [.command, .shift, .option, .control, .capsLock, .function]
            )
            if flags.isEmpty {
                action(true)
                return
            }
            if Date() >= deadline {
                NSLog("Plainly: modifier wait timeout, firing anyway (flags=\(flags.rawValue))")
                action(false)
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + modifierPollInterval) {
                check()
            }
        }

        check()
    }

    /// Temporary extractor — Phase 3 will replace with a proper PlainTextifier
    /// that handles HTML, RTF, and Markdown.
    ///
    /// Tries, in order: the system pasteboard's own `.string` convenience
    /// (which collapses across all items), then any `.string` entry in the
    /// snapshot, then any non-empty string value under any type.
    private static func extractPlainText(from snapshot: ClipboardSnapshot) -> String? {
        if let s = NSPasteboard.general.string(forType: .string), !s.isEmpty {
            return s
        }
        for item in snapshot.items {
            if let s = item.typeStringMap[.string], !s.isEmpty {
                return s
            }
        }
        for item in snapshot.items {
            for (_, s) in item.typeStringMap where !s.isEmpty {
                return s
            }
        }
        return nil
    }
}
