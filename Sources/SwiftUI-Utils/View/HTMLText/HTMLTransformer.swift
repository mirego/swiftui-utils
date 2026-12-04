import CryptoKit
import Foundation
import os

struct HTMLStyleSheet: Hashable {
    var font: HTMLFont = .system
    var lineSpacing: CGFloat?
    var kerning: CGFloat = 0
}

struct HTMLRenderRequest: Hashable {
    var html: String
    var style: HTMLStyleSheet

    var cacheKey: NSString {
        var hasher = SHA256()
        hasher.appendField("swiftui-utils.html.v2")
        hasher.appendField(html)
        hasher.appendField(style.font.name)
        hasher.appendField(String(describing: Double(style.font.size)))
        hasher.appendField(style.lineSpacing.map { String(describing: Double($0)) })
        hasher.appendField(String(describing: Double(style.kerning)))
        return hasher.finalize().map { String(format: "%02x", $0) }.joined() as NSString
    }
}

@MainActor
final class HTMLTransformer: ObservableObject {
    @Published private(set) var html = NSAttributedString(string: "")

    private let logger = Logger(subsystem: "HTMLText", category: "Transformer")
    private let parser = FoundationHTMLParser()

    private var cache: NSCache<NSString, NSAttributedString>?
    private var currentRequest: HTMLRenderRequest?
    private var pendingRequest: HTMLRenderRequest?
    private var task: Task<Void, Never>?
    private var isParsing = false

    func update(_ request: HTMLRenderRequest, cacheConfiguration: HTMLCacheConfiguration) {
        cache = cacheConfiguration.cache
        guard request != currentRequest else {
            return
        }

        currentRequest = request
        pendingRequest = nil

        guard !request.html.isEmpty else {
            html = NSAttributedString(string: "")
            return
        }

        if let cached = cache?.object(forKey: request.cacheKey) {
            html = cached
            return
        }

        pendingRequest = request
        scheduleParse()
    }

    private func scheduleParse() {
        guard task == nil else {
            return
        }
        
        task = Task { @MainActor [weak self] in
            self?.performScheduledParse()
            self?.task = nil
        }
    }

    private func performScheduledParse() {
        guard !isParsing, let request = pendingRequest else { return }
        pendingRequest = nil

        isParsing = true
        let result: NSAttributedString?
        do {
            result = try parser.parse(request)
        } catch {
            logger.warning("Failed to parse HTML: \(error.localizedDescription)")
            result = nil
        }
        isParsing = false

        if let result {
            cache?.setObject(result, forKey: request.cacheKey)
        }
        if request == currentRequest {
            html = result ?? NSAttributedString(string: "")
        }
        if pendingRequest != nil {
            scheduleParse()
        }
    }
}

private extension SHA256 {
    mutating func appendField(_ value: String?) {
        guard let value else {
            update(data: Data([0]))
            return
        }
        let bytes = Data(value.utf8)
        update(data: Data([1]))
        update(data: withUnsafeBytes(of: UInt64(bytes.count).bigEndian) { Data($0) })
        update(data: bytes)
    }
}
