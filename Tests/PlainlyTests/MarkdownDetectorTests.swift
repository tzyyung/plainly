import Testing
@testable import Plainly

@Suite("MarkdownDetector")
struct MarkdownDetectorTests {

    // MARK: Rule 1 — ATX headings
    @Test func headingPositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("# Hello"))
        #expect(MarkdownDetector.looksLikeMarkdown("paragraph\n\n### Subhead\nmore"))
    }
    @Test func headingNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("#hashtag"))
        #expect(!MarkdownDetector.looksLikeMarkdown("C# is a language"))
    }

    // MARK: Rule 2 — Fenced code blocks
    @Test func fencePositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("```swift\nlet x = 1\n```"))
        #expect(MarkdownDetector.looksLikeMarkdown("~~~\ncode\n~~~"))
    }
    @Test func fenceNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("backticks `x` inline"))
        #expect(!MarkdownDetector.looksLikeMarkdown("a - b ~~ c"))
    }

    // MARK: Rule 3 — Bold
    @Test func boldPositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("This is **very** important"))
        #expect(MarkdownDetector.looksLikeMarkdown("__bold__ text"))
    }
    @Test func boldNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("a * b * c"))
        #expect(!MarkdownDetector.looksLikeMarkdown("file_name_here.txt"))
    }

    // MARK: Rule 4 — Links
    @Test func linkPositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("see [docs](https://example.com)"))
        #expect(MarkdownDetector.looksLikeMarkdown("[label](./path)"))
    }
    @Test func linkNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("array[0] and func(arg)"))
        #expect(!MarkdownDetector.looksLikeMarkdown("plain https://example.com"))
    }

    // MARK: Rule 5 — Images
    @Test func imagePositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("![alt](img.png)"))
        #expect(MarkdownDetector.looksLikeMarkdown("before ![](x.jpg) after"))
    }
    @Test func imageNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("negation !flag"))
        #expect(!MarkdownDetector.looksLikeMarkdown("!important"))
    }

    // MARK: Rule 6 — Blockquote
    @Test func quotePositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("> quoted"))
        #expect(MarkdownDetector.looksLikeMarkdown("intro\n> cited line\ntail"))
    }
    @Test func quoteNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown(">redirect"))
        #expect(!MarkdownDetector.looksLikeMarkdown("x > y comparison"))
    }

    // MARK: Rule 7 — Unordered list
    @Test func unorderedPositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("- one\n- two"))
        #expect(MarkdownDetector.looksLikeMarkdown("* alpha\n* beta\n* gamma"))
    }
    @Test func unorderedNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("- single"))
        #expect(!MarkdownDetector.looksLikeMarkdown("5 - 3 = 2"))
    }

    // MARK: Rule 8 — Ordered list
    @Test func orderedPositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("1. first\n2. second"))
        #expect(MarkdownDetector.looksLikeMarkdown("1. a\n2. b\n3. c"))
    }
    @Test func orderedNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("1. only"))
        #expect(!MarkdownDetector.looksLikeMarkdown("version 1.0.0 released"))
    }

    // MARK: Rule 9 — Table separator
    @Test func tablePositive() {
        #expect(MarkdownDetector.looksLikeMarkdown("| a | b |\n| --- | --- |\n| 1 | 2 |"))
        #expect(MarkdownDetector.looksLikeMarkdown("|---|---|"))
    }
    @Test func tableNegative() {
        #expect(!MarkdownDetector.looksLikeMarkdown("| not a table"))
        #expect(!MarkdownDetector.looksLikeMarkdown("--- divider ---"))
    }

    // MARK: Overall negatives
    @Test func plainProseIsNotMarkdown() {
        #expect(!MarkdownDetector.looksLikeMarkdown("Hello, world. How are you today?"))
        #expect(!MarkdownDetector.looksLikeMarkdown(""))
    }
    @Test func codeSnippetIsNotMarkdown() {
        #expect(!MarkdownDetector.looksLikeMarkdown("let x = 5 * 3"))
        #expect(!MarkdownDetector.looksLikeMarkdown("if (a && b) { return; }"))
    }
}
