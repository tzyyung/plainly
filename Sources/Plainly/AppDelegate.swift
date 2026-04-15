import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private let hotkey = HotkeyManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupHotkey()
        promptAccessibilityIfNeeded()
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(
            systemSymbolName: "doc.plaintext",
            accessibilityDescription: "Plainly"
        )

        let menu = NSMenu()
        menu.addItem(
            withTitle: "Plainly — Paste Plain (⇧⌘V)",
            action: nil,
            keyEquivalent: ""
        )
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Plainly",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        item.menu = menu
        statusItem = item
    }

    // MARK: - Hotkey

    private func setupHotkey() {
        hotkey.register { [weak self] in
            self?.handleHotkey()
        }
    }

    private func handleHotkey() {
        // Phase 1 smoke test: just forward a ⌘V to prove the pipeline works.
        // Phase 2 will replace this with snapshot → plain-text-ify → paste → restore.
        NSLog("Plainly: hotkey triggered")
        KeySimulator.pressCmdV()
    }

    // MARK: - Accessibility

    private func promptAccessibilityIfNeeded() {
        let trusted = AXIsProcessTrustedWithOptions(
            [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        )
        if !trusted {
            NSLog("Plainly: Accessibility permission not granted yet")
        }
    }
}
