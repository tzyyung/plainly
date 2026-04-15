# Plainly

A macOS menu bar app that adds a global hotkey (`⇧⌘V`) for pasting clipboard content as plain text — while leaving the original clipboard untouched.

Handles three input formats:

- **Rich text** (RTF / RTFD) from apps like Pages, Word, Notes
- **HTML** from browsers and email
- **Markdown source** (heuristically detected — only converts when strong Markdown syntax is present)

## Why

Existing tools each handle only part of this:

- `⌘⌥⇧V` (macOS native "Paste and Match Style") strips rich text and HTML styling but leaves Markdown syntax intact
- [Plain Pasta](https://github.com/hisaac/PlainPasta) is unmaintained and automatically overwrites the clipboard, so you can never get the original formatting back
- Clipboard managers like [Maccy](https://github.com/p0deje/Maccy) do plain-text paste but don't strip Markdown syntax
- [Pure Paste](https://sindresorhus.com/pure-paste) is closed source

Plainly combines all three behaviors, is open source (MIT), preserves the original clipboard, and requires no configuration.

## Build

Requires only Xcode Command Line Tools (`xcode-select --install`). No full Xcode.app needed.

```bash
./build.sh                    # Produces build/Plainly.app
open build/Plainly.app        # Run in place
# or:
./install.sh                  # Install to /Applications/
```

## Usage

1. Launch Plainly (menu bar icon appears)
2. Grant Accessibility permission when prompted (System Settings → Privacy & Security → Accessibility)
3. Copy any styled text, HTML, or Markdown
4. Press `⇧⌘V` wherever you want to paste as plain text
5. The original clipboard is restored automatically, so `⌘V` afterwards still pastes the formatted version

## Credits

Built on patterns from:

- [Plain Pasta](https://github.com/hisaac/PlainPasta) — pasteboard type filtering
- [Maccy](https://github.com/p0deje/Maccy) — `Clipboard.paste()` CGEvent pattern
- [Clipy](https://github.com/Clipy/Clipy) — original paste service pattern
- yabomish — CLT-only macOS build pipeline reference

## License

MIT. See [LICENSE](LICENSE).
