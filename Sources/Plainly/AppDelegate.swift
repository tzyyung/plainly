import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem?
    private let hotkey = HotkeyManager()
    private var recorderWindow: HotkeyRecorderWindow?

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

        let hotkeyDisplay = hotkey.currentBinding?.displayString ?? "未設定"
        menu.addItem(
            withTitle: "Plainly — 貼為純文字（\(hotkeyDisplay)）",
            action: nil,
            keyEquivalent: ""
        )
        menu.addItem(.separator())

        let recorderItem = NSMenuItem(
            title: "變更熱鍵…",
            action: #selector(openHotkeyRecorder),
            keyEquivalent: ""
        )
        recorderItem.target = self
        menu.addItem(recorderItem)

        menu.addItem(.separator())

        let accTitle = "輔助使用權限：" + (hasAccessibility() ? "✅ 已授權" : "⚠️ 未授權")
        let accItem = NSMenuItem(
            title: accTitle,
            action: #selector(openAccessibilitySettings),
            keyEquivalent: ""
        )
        accItem.target = self
        menu.addItem(accItem)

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
        let binding = HotkeyBinding.load()
        hotkey.register(binding: binding) { [weak self] in
            self?.handleHotkey()
        }
    }

    @objc private func openHotkeyRecorder() {
        let current = hotkey.currentBinding ?? .default
        let window = HotkeyRecorderWindow(current: current) { [weak self] binding in
            guard let self else { return }
            if let binding {
                binding.save()
                self.hotkey.register(binding: binding) { [weak self] in
                    self?.handleHotkey()
                }
                self.rebuildMenu()
            }
            self.recorderWindow = nil
        }
        recorderWindow = window
        window.show()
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

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Plainly"
        alert.informativeText = """
            一個開源的 macOS 小工具：按 ⇧⌘V 把剪貼簿內容貼為純文字，\
            並且保留原本的剪貼簿內容。

            支援 Rich Text、HTML、Markdown 原始碼。

            MIT 授權。
            """
        alert.addButton(withTitle: "好")
        alert.runModal()
    }
}
