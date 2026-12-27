public import Git
public import Package_Manager_Model
public import Path

extension Package.Manifest.Clause {

    @frozen public struct Declared: Swift.Equatable {

        public let text: Swift.String

        public init(_ text: Swift.String) {
            self.text = text
        }
    }
}

extension Package.Manifest.Clause.Declared {

    public var url: Package.Manifest.Dependency.Location? {
        quoted(after: "url:").flatMap { Package.Manifest.Dependency.Location($0) }
    }

    public var path: Path::Path? {
        guard let text = quoted(after: "path:") else { return nil }
        do {
            return try Path::Path(validating: text)
        } catch {
            return nil
        }
    }

    public var branch: Git.Branch? {
        quoted(after: "branch:").flatMap { Git.Branch(rawValue: $0) }
    }
}

extension Package.Manifest.Clause.Declared {

    private func quoted(after label: Swift.String) -> Swift.String? {
        let quote = Swift.UInt8(ascii: "\"" as Swift.Unicode.Scalar)
        let bytes = text.utf8Span.span
        let label = label.utf8Span.span
        var start = 0
        while start < bytes.count {
            var offset = 0
            while offset < label.count, start + offset < bytes.count, bytes[start + offset] == label[offset] {
                offset += 1
            }
            guard offset < label.count else { break }
            start += 1
        }
        while start < bytes.count, bytes[start] != quote { start += 1 }
        guard start < bytes.count else { return nil }
        let open = start + 1
        var close = start + 1
        while close < bytes.count, bytes[close] != quote { close += 1 }
        guard close < bytes.count else { return nil }
        return Swift.String(Swift.Substring(text.utf8.prefix(close).dropFirst(max(0, open))))
    }
}

extension Package.Manifest.Clause.Declared: Swift.Hashable {}
