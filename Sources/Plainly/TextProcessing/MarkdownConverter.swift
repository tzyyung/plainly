import Foundation
import Markdown

/// Renders Markdown source to plain text by walking the swift-markdown AST
/// and collecting only human-facing text (no syntax, no URLs).
///
/// Rules:
/// - Headings, paragraphs, list items, quotes → text + trailing blank line
/// - Emphasis / strong / strikethrough → unwrap to inner text
/// - Inline code → inner text
/// - Code blocks → raw contents as a paragraph
/// - Links → link text only (drop URL)
/// - Images → alt text only (drop URL)
/// - Thematic break → blank line
/// - Tables → cell text separated by tab, rows by newline
enum MarkdownConverter {
    static func convert(_ source: String) -> String {
        let dedented = dedent(source)
        let document = Document(parsing: dedented)
        var walker = PlainTextWalker()
        walker.visit(document)
        return walker.finish()
    }

    /// Remove the longest common leading-whitespace prefix from all non-empty
    /// lines. Copies from the Terminal often arrive with a uniform indent that
    /// CommonMark would otherwise interpret as an indented code block.
    private static func dedent(_ text: String) -> String {
        let lines = text.components(separatedBy: "\n")
        let nonEmpty = lines.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        guard !nonEmpty.isEmpty else { return text }

        let minIndent = nonEmpty.map { line -> Int in
            line.prefix(while: { $0 == " " || $0 == "\t" }).count
        }.min() ?? 0

        guard minIndent > 0 else { return text }

        return lines.map { line -> String in
            if line.count >= minIndent {
                return String(line.dropFirst(minIndent))
            }
            return line
        }.joined(separator: "\n")
    }
}

private struct PlainTextWalker: MarkupWalker {
    private var output = ""

    mutating func finish() -> String {
        while output.hasSuffix("\n\n\n") {
            output.removeLast()
        }
        return output.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private mutating func append(_ s: String) {
        output += s
    }

    private mutating func ensureBlankLine() {
        if output.isEmpty { return }
        if output.hasSuffix("\n\n") { return }
        if output.hasSuffix("\n") {
            output += "\n"
        } else {
            output += "\n\n"
        }
    }

    private mutating func visitChildren(_ markup: Markup) {
        for child in markup.children {
            visit(child)
        }
    }

    mutating func visitDocument(_ document: Document) {
        visitChildren(document)
    }

    mutating func visitParagraph(_ paragraph: Paragraph) {
        visitChildren(paragraph)
        ensureBlankLine()
    }

    mutating func visitHeading(_ heading: Heading) {
        visitChildren(heading)
        ensureBlankLine()
    }

    mutating func visitText(_ text: Markdown.Text) {
        append(text.string)
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) {
        visitChildren(emphasis)
    }

    mutating func visitStrong(_ strong: Strong) {
        visitChildren(strong)
    }

    mutating func visitStrikethrough(_ strikethrough: Strikethrough) {
        visitChildren(strikethrough)
    }

    mutating func visitInlineCode(_ inlineCode: InlineCode) {
        append(inlineCode.code)
    }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) {
        append(codeBlock.code.trimmingCharacters(in: .newlines))
        ensureBlankLine()
    }

    mutating func visitLink(_ link: Link) {
        visitChildren(link)
    }

    mutating func visitImage(_ image: Image) {
        visitChildren(image)
    }

    mutating func visitLineBreak(_ lineBreak: LineBreak) {
        append("\n")
    }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) {
        append(" ")
    }

    mutating func visitThematicBreak(_ thematicBreak: ThematicBreak) {
        ensureBlankLine()
    }

    mutating func visitBlockQuote(_ blockQuote: BlockQuote) {
        visitChildren(blockQuote)
        ensureBlankLine()
    }

    mutating func visitUnorderedList(_ unorderedList: UnorderedList) {
        visitChildren(unorderedList)
        ensureBlankLine()
    }

    mutating func visitOrderedList(_ orderedList: OrderedList) {
        visitChildren(orderedList)
        ensureBlankLine()
    }

    mutating func visitListItem(_ listItem: ListItem) {
        visitChildren(listItem)
        if !output.hasSuffix("\n") { output += "\n" }
    }

    mutating func visitTable(_ table: Markdown.Table) {
        visitChildren(table)
        ensureBlankLine()
    }

    mutating func visitTableHead(_ tableHead: Markdown.Table.Head) {
        visitRow(Array(tableHead.cells))
    }

    mutating func visitTableBody(_ tableBody: Markdown.Table.Body) {
        for row in tableBody.rows {
            visitRow(Array(row.cells))
        }
    }

    private mutating func visitRow(_ cells: [Markdown.Table.Cell]) {
        var pieces: [String] = []
        for cell in cells {
            var inner = PlainTextWalker()
            for child in cell.children { inner.visit(child) }
            pieces.append(inner.finish())
        }
        append(pieces.joined(separator: "\t"))
        append("\n")
    }

    mutating func visitHTMLBlock(_ html: HTMLBlock) {
        append(html.rawHTML)
        ensureBlankLine()
    }

    mutating func visitInlineHTML(_ inlineHTML: InlineHTML) {
        append(inlineHTML.rawHTML)
    }
}
