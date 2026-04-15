import AppKit

/// Converts rich text formats (HTML, RTF, RTFD) to plain text via
/// `NSAttributedString`. Returns `nil` if the data can't be decoded.
enum RichTextConverter {
    static func fromHTML(_ data: Data) -> String? {
        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.html,
            .characterEncoding: String.Encoding.utf8.rawValue
        ]
        guard let attr = try? NSAttributedString(data: data, options: options, documentAttributes: nil) else {
            return nil
        }
        return attr.string
    }

    static func fromRTF(_ data: Data) -> String? {
        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.rtf
        ]
        guard let attr = try? NSAttributedString(data: data, options: options, documentAttributes: nil) else {
            return nil
        }
        return attr.string
    }

    static func fromRTFD(_ data: Data) -> String? {
        let options: [NSAttributedString.DocumentReadingOptionKey: Any] = [
            .documentType: NSAttributedString.DocumentType.rtfd
        ]
        guard let attr = try? NSAttributedString(data: data, options: options, documentAttributes: nil) else {
            return nil
        }
        return attr.string
    }
}
