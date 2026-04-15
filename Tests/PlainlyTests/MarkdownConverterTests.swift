import Testing
@testable import Plainly

@Suite("MarkdownConverter")
struct MarkdownConverterTests {

    @Test func headingBoldAndLink() {
        let input = "# Title\n\n**bold** and [link text](https://example.com)"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("Title"))
        #expect(output.contains("bold"))
        #expect(output.contains("link text"))
        #expect(!output.contains("**"))
        #expect(!output.contains("https://example.com"))
    }

    @Test func imageKeepsAltDropsURL() {
        let input = "![alt text](https://example.com/x.png)"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("alt text"))
        #expect(!output.contains("https://example.com/x.png"))
        #expect(!output.contains("!["))
    }

    @Test func unorderedList() {
        let input = "- apple\n- banana\n- cherry"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("apple"))
        #expect(output.contains("banana"))
        #expect(output.contains("cherry"))
        #expect(!output.contains("- apple"))
    }

    @Test func inlineCodeAndCodeBlock() {
        let input = "Use `foo()` like:\n\n```\nlet x = 1\n```"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("foo()"))
        #expect(output.contains("let x = 1"))
        #expect(!output.contains("`"))
    }

    @Test func chineseBoldMixed() {
        let input = "**粗體**中文 normal"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("粗體"))
        #expect(output.contains("中文"))
        #expect(!output.contains("**"))
    }

    @Test func blockquote() {
        let input = "> quoted text\n\nregular"
        let output = MarkdownConverter.convert(input)
        #expect(output.contains("quoted text"))
        #expect(output.contains("regular"))
        #expect(!output.contains(">"))
    }
}
