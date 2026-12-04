import Foundation
import UIKit

@MainActor
protocol HTMLParsing {
    func parse(_ request: HTMLRenderRequest) throws -> NSAttributedString
}

struct FoundationHTMLParser: HTMLParsing {
    func parse(_ request: HTMLRenderRequest) throws -> NSAttributedString {
        let result = try NSMutableAttributedString(
            data: Data(request.document.utf8),
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue
            ],
            documentAttributes: nil
        )

        result.apply(style: request.style)
        return result.trimmingTrailingCharacters(in: .newlines)
    }
}

extension HTMLRenderRequest {
    var document: String {
        """
        <html>
        <head>
            <meta charset="utf-8">
            <style>
                html, body { margin: 0; padding: 0; -webkit-text-size-adjust: none; }
                body {
                    font-family: \(cssFontFamily);
                    font-size: \(style.font.size)px;
                }
            </style>
        </head>
        <body>\(html)</body>
        </html>
        """
    }

    var cssFontFamily: String {
        guard let name = style.font.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
            return "-apple-system, sans-serif"
        }

        let escaped = name
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
        return "\"\(escaped)\", -apple-system, sans-serif"
    }
}

extension NSMutableAttributedString {
    func apply(style: HTMLStyleSheet) {
        let fullRange = NSRange(location: 0, length: length)
        guard fullRange.length > 0 else {
            return
        }

        beginEditing()
        defer { endEditing() }

        addAttribute(.kern, value: style.kerning, range: fullRange)
        enumerateAttribute(.link, in: fullRange) { value, range, _ in
            guard value != nil else {
                return
            }
            removeAttribute(.underlineStyle, range: range)
        }

        guard let lineSpacing = style.lineSpacing else {
            return
        }
        enumerateAttribute(.paragraphStyle, in: fullRange) { value, range, _ in
            let paragraphStyle = (value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle
                ?? NSMutableParagraphStyle()
            paragraphStyle.lineSpacing = lineSpacing
            addAttribute(.paragraphStyle, value: paragraphStyle, range: range)
        }
    }
    
    func trimmingTrailingCharacters(in characters: CharacterSet) -> NSMutableAttributedString {
        guard !string.isEmpty else {
            return self
        }

        let result = NSMutableAttributedString(attributedString: self)
        while let last = result.string.unicodeScalars.last, characters.contains(last) {
            result.deleteCharacters(in: NSRange(location: result.length - 1, length: 1))
        }
        return result
    }
}
