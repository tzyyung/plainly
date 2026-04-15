import AppKit

/// Extracts a plain-text representation from a clipboard snapshot.
///
/// Strategy (in order of preference):
/// 1. HTML  → `NSAttributedString(html:)`  .string
/// 2. RTFD  → `NSAttributedString(rtfd:)`  .string
/// 3. RTF   → `NSAttributedString(rtf:)`   .string
/// 4. Plain `.string` fallback
enum PlainTextifier {
    static func convert(_ snapshot: ClipboardSnapshot) -> String? {
        for item in snapshot.items {
            if let data = item.typeDataMap[.html],
               let s = RichTextConverter.fromHTML(data),
               !s.isEmpty {
                return maybeRenderMarkdown(s)
            }
            if let data = item.typeDataMap[.rtfd],
               let s = RichTextConverter.fromRTFD(data),
               !s.isEmpty {
                return maybeRenderMarkdown(s)
            }
            if let data = item.typeDataMap[.rtf],
               let s = RichTextConverter.fromRTF(data),
               !s.isEmpty {
                return maybeRenderMarkdown(s)
            }
        }

        for item in snapshot.items {
            if let s = item.typeStringMap[.string], !s.isEmpty {
                return maybeRenderMarkdown(s)
            }
        }

        for item in snapshot.items {
            for (_, s) in item.typeStringMap where !s.isEmpty {
                return maybeRenderMarkdown(s)
            }
        }

        return nil
    }

    /// If the string looks like Markdown source, render it to prose via
    /// `MarkdownConverter`. Otherwise return it unchanged.
    private static func maybeRenderMarkdown(_ text: String) -> String {
        guard MarkdownDetector.looksLikeMarkdown(text) else { return text }
        let rendered = MarkdownConverter.convert(text)
        return rendered.isEmpty ? text : rendered
    }
}
