import AppKit

/// A small modal window that captures the next ⌘/⌥/⌃+key combination the
/// user presses and returns it as a `HotkeyBinding`.
///
/// Used from the status-bar menu's "變更熱鍵…" item.
final class HotkeyRecorderWindow: NSWindowController {
    typealias Completion = (HotkeyBinding?) -> Void

    private let completion: Completion
    private let label: NSTextField
    private var keyMonitor: Any?
    private var captured: HotkeyBinding?

    init(current: HotkeyBinding, completion: @escaping Completion) {
        self.completion = completion

        let size = NSSize(width: 360, height: 160)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "變更熱鍵"
        window.isReleasedWhenClosed = false
        window.center()

        let title = NSTextField(labelWithString: "請按下想要的熱鍵組合")
        title.font = .systemFont(ofSize: 13)
        title.alignment = .center

        let label = NSTextField(labelWithString: current.displayString)
        label.font = .systemFont(ofSize: 28, weight: .medium)
        label.alignment = .center
        label.textColor = .secondaryLabelColor
        self.label = label

        let hint = NSTextField(labelWithString: "必須包含 ⌘ / ⌥ / ⌃ 其中一個")
        hint.font = .systemFont(ofSize: 11)
        hint.alignment = .center
        hint.textColor = .tertiaryLabelColor

        let stack = NSStackView(views: [title, label, hint])
        stack.orientation = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        let content = NSView(frame: NSRect(origin: .zero, size: size))
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            stack.widthAnchor.constraint(lessThanOrEqualTo: content.widthAnchor, constant: -40)
        ])
        window.contentView = content

        super.init(window: window)
    }

    required init?(coder: NSCoder) { fatalError() }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == UInt16(53) /* kVK_Escape */ {
                self.finish(with: nil)
                return nil
            }
            if let binding = HotkeyBinding.from(event: event) {
                self.captured = binding
                self.label.stringValue = binding.displayString
                self.label.textColor = .labelColor

                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    self.finish(with: binding)
                }
                return nil
            }
            return event
        }
    }

    private func finish(with binding: HotkeyBinding?) {
        if let keyMonitor {
            NSEvent.removeMonitor(keyMonitor)
            self.keyMonitor = nil
        }
        close()
        completion(binding ?? captured)
    }

    func windowWillClose(_ notification: Notification) {
        if keyMonitor != nil {
            finish(with: nil)
        }
    }
}
