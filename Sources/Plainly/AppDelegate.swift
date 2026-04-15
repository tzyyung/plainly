import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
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
        item.behavior = .removalAllowed
        item.isVisible = true
        statusItem = item
        refreshStatusIcon()

        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        rebuildMenu()
    }

    private func refreshStatusIcon() {
        guard let button = statusItem?.button else { return }
        let symbol = hasAccessibility() ? "doc.plaintext" : "exclamationmark.triangle"
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "Plainly")
        image?.isTemplate = true
        button.image = image
        button.title = image == nil ? "Pln" : ""
        button.imagePosition = .imageLeading
    }

    private func rebuildMenu() {
        guard let menu = statusItem?.menu else { return }
        menu.removeAllItems()

        menu.addItem(
            withTitle: "Plainly — 貼為純文字（⇧⌘V）",
            action: nil,
            keyEquivalent: ""
        )
        menu.addItem(.separator())

        let accTitle = "輔助使用權限：" + (hasAccessibility() ? "✅ 已授權" : "⚠️ 未授權")
        let accItem = NSMenuItem(
            title: accTitle,
            action: #selector(openAccessibilitySettings),
            keyEquivalent: ""
        )
        accItem.target = self
        menu.addItem(accItem)

        let autoTitle = "自動化權限：" + (hasAutomation() ? "✅ 已授權" : "⚠️ 未授權")
        let autoItem = NSMenuItem(
            title: autoTitle,
            action: #selector(openAutomationSettings),
            keyEquivalent: ""
        )
        autoItem.target = self
        menu.addItem(autoItem)

        menu.addItem(.separator())

        let aboutItem = NSMenuItem(
            title: "關於 Plainly",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(
            withTitle: "結束 Plainly",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
    }

    // MARK: - NSMenuDelegate

    func menuWillOpen(_ menu: NSMenu) {
        refreshStatusIcon()
        rebuildMenu()
    }

    // MARK: - Hotkey

    private func setupHotkey() {
        hotkey.register { [weak self] in
            self?.handleHotkey()
        }
    }

    private func handleHotkey() {
        NSLog("Plainly: hotkey triggered")
        if !hasAccessibility() {
            showAccessibilityAlert()
            return
        }
        PastePipeline.run()
    }

    // MARK: - Permissions

    private func hasAccessibility() -> Bool {
        AXIsProcessTrustedWithOptions(nil)
    }

    /// Check if Plainly is allowed to send Apple events to System Events
    /// (required because KeySimulator delegates the synthetic ⌘V there).
    /// Set `askIfNeeded` to `true` to trigger the system consent prompt
    /// when status is still "undecided".
    private func hasAutomation(askIfNeeded: Bool = false) -> Bool {
        let target = NSAppleEventDescriptor(
            descriptorType: typeApplicationBundleID,
            data: "com.apple.systemevents".data(using: .utf8)!
        )!
        var targetDesc = target.aeDesc!.pointee
        let status = AEDeterminePermissionToAutomateTarget(
            &targetDesc,
            typeWildCard,
            typeWildCard,
            askIfNeeded
        )
        return status == noErr
    }

    private func promptAccessibilityIfNeeded() {
        guard !hasAccessibility() else { return }
        NSLog("Plainly: Accessibility permission not granted yet")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.showAccessibilityAlert()
        }
    }

    private func showAccessibilityAlert() {
        let alert = NSAlert()
        alert.messageText = "Plainly 需要「輔助使用」權限"
        alert.informativeText = """
            Plainly 透過模擬 ⌘V 按鍵來貼上純文字，需要「輔助使用」權限。\
            請到「系統設定 → 隱私權與安全性 → 輔助使用」，勾選 Plainly。

            提醒：如果你剛重新編譯過 Plainly，可能要先把舊的項目移除再重新加入，\
            因為 ad-hoc 簽章每次編譯都會改變 App 的識別 hash。
            """
        alert.addButton(withTitle: "開啟輔助使用設定")
        alert.addButton(withTitle: "稍後")
        if alert.runModal() == .alertFirstButtonReturn {
            openAccessibilitySettings()
        }
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func openAutomationSettings() {
        // If Plainly is not yet in the Automation list, ask the system to
        // register the intent and (if undecided) show the consent prompt.
        if !hasAutomation(askIfNeeded: true) {
            NSLog("Plainly: automation not granted after prompt attempt")
        }
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!
        NSWorkspace.shared.open(url)
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Plainly"
        alert.informativeText = """
            一個開源的 macOS 小工具：按 ⇧⌘V 把剪貼簿內容貼為純文字，\
            並且保留原本的剪貼簿內容。

            支援 Rich Text、HTML、Markdown 原始碼。

            MIT 授權。感謝 Plain Pasta、Maccy、Clipy 提供靈感與參考實作。
            """
        alert.addButton(withTitle: "好")
        alert.runModal()
    }
}
