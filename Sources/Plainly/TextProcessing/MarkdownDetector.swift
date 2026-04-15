import Foundation

/// Heuristic detector for "does this plain-text string look like Markdown
/// source code that the user wants rendered down to prose?"
///
/// Conservative on purpose: we'd rather leave obvious-looking code or prose
/// alone than accidentally strip formatting from it. A string is considered
/// Markdown only if it matches at least one *strong* signal.
enum MarkdownDetector {
    static func looksLikeMarkdown(_ text: String) -> Bool {
        guard !text.isEmpty else { return false }
        let lines = text.split(whereSeparator: \.isNewline).map(String.init)

        // 1. ATX heading: `#` to `######` followed by a space and text
        let headingRegex = #"(?m)^#{1,6} \S"#
        if text.range(of: headingRegex, options: .regularExpression) != nil {
            return true
        }

        // 2. Fenced code block opener: ``` or ~~~ at start of line
        let fenceRegex = #"(?m)^(```|~~~)"#
        if text.range(of: fenceRegex, options: .regularExpression) != nil {
            return true
        }

        // 3. Bold with ** or __
        let boldRegex = #"(\*\*|__)(?=\S)(.+?)(?<=\S)\1"#
        if text.range(of: boldRegex, options: .regularExpression) != nil {
            return true
        }

        // 4. Link: [text](url)
        let linkRegex = #"\[[^\]\n]+\]\([^\)\n]+\)"#
        if text.range(of: linkRegex, options: .regularExpression) != nil {
            return true
        }

        // 5. Image: ![alt](url)
        let imageRegex = #"!\[[^\]\n]*\]\([^\)\n]+\)"#
        if text.range(of: imageRegex, options: .regularExpression) != nil {
            return true
        }

        // 6. Blockquote: line starting with `> `
        let quoteRegex = #"(?m)^> "#
        if text.range(of: quoteRegex, options: .regularExpression) != nil {
            return true
        }

        // 7. Unordered list: at least 2 lines starting with `- `, `* `, or `+ `
        let bulletCount = lines.reduce(into: 0) { count, line in
            if line.range(of: #"^\s{0,3}[-*+] \S"#, options: .regularExpression) != nil {
                count += 1
            }
        }
        if bulletCount >= 2 { return true }

        // 8. Ordered list: at least 2 lines starting with `N. `
        let orderedCount = lines.reduce(into: 0) { count, line in
            if line.range(of: #"^\s{0,3}\d+\. \S"#, options: .regularExpression) != nil {
                count += 1
            }
        }
        if orderedCount >= 2 { return true }

        // 9. Table separator row: `| --- |` or `|---|`
        let tableRegex = #"(?m)^\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)+\|?\s*$"#
        if text.range(of: tableRegex, options: .regularExpression) != nil {
            return true
        }

        return false
    }
}
