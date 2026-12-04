import UIKit
import XCTest
@testable import SwiftUIUtils

@MainActor
final class HTMLParserTests: XCTestCase {
    func testParsesTextAndInlineAttributes() throws {
        let result = try parse("<b>Bold</b> and <i>Italic</i>")

        XCTAssertEqual(result.string.trimmingCharacters(in: .whitespacesAndNewlines), "Bold and Italic")
        let bold = try XCTUnwrap(result.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
        let italicIndex = (result.string as NSString).range(of: "Italic").location
        let italic = try XCTUnwrap(result.attribute(.font, at: italicIndex, effectiveRange: nil) as? UIFont)
        XCTAssertTrue(bold.fontDescriptor.symbolicTraits.contains(.traitBold))
        XCTAssertTrue(italic.fontDescriptor.symbolicTraits.contains(.traitItalic))
    }

    func testParsesListsAndEntities() throws {
        let result = try parse("<ul><li>One</li><li>Fish &amp; chips</li></ul>")
        XCTAssertTrue(result.string.contains("One"))
        XCTAssertTrue(result.string.contains("Fish & chips"))
        XCTAssertTrue(result.string.contains("\n"))
    }

    func testLinksDoNotHaveUnderlines() throws {
        let result = try parse(#"Visit <a href="https://example.com">site</a>"#)
        let index = (result.string as NSString).range(of: "site").location
        let url = try XCTUnwrap(result.attribute(.link, at: index, effectiveRange: nil) as? URL)
        XCTAssertEqual(url.scheme, "https")
        XCTAssertEqual(url.host, "example.com")
        XCTAssertNil(result.attribute(.underlineStyle, at: index, effectiveRange: nil))
    }

    func testStyleAttributesAreApplied() throws {
        let result = try FoundationHTMLParser().parse(
            HTMLRenderRequest(
                html: "<p>Text</p>",
                style: HTMLStyleSheet(font: .system(size: 20), lineSpacing: 8, kerning: 1.5)
            )
        )

        let font = try XCTUnwrap(result.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)
        XCTAssertEqual(font.pointSize, 20, accuracy: 0.5)
        XCTAssertEqual((result.attribute(.kern, at: 0, effectiveRange: nil) as? NSNumber)?.doubleValue, 1.5)
        XCTAssertEqual((result.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.lineSpacing, 8)
    }

    func testCacheKeyIncludesAllRenderInputs() {
        let base = HTMLRenderRequest(html: "A", style: HTMLStyleSheet())
        var changed = base
        changed.html = "B"
        XCTAssertNotEqual(base.cacheKey, changed.cacheKey)
        changed = base
        changed.style.kerning = 1
        XCTAssertNotEqual(base.cacheKey, changed.cacheKey)
        changed = base
        changed.style.lineSpacing = 8
        XCTAssertNotEqual(base.cacheKey, changed.cacheKey)
    }

    private func parse(_ html: String) throws -> NSAttributedString {
        try FoundationHTMLParser().parse(HTMLRenderRequest(html: html, style: .init()))
    }
}
