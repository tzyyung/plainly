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
                return s
            }
            if let data = item.typeDataMap[.rtfd],
               let s = RichTextConverter.fromRTFD(data),
               !s.isEmpty {
                return s
            }
            if let data = item.typeDataMap[.rtf],
               let s = RichTextConverter.fromRTF(data),
               !s.isEmpty {
                return s
            }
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
