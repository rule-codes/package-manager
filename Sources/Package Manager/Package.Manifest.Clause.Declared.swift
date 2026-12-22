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
        let bytes = [Swift.UInt8](text.utf8)
        let needle = [Swift.UInt8](label.utf8)
        let located = Package.Manifest.Clause.firstIndex(of: needle, in: bytes, from: 0)
        guard let labelStart = located else { return nil }

        let quote = Swift.UInt8(ascii: "\"" as Swift.Unicode.Scalar)
        var index = labelStart + needle.count
        while index < bytes.count, bytes[index] != quote { index += 1 }
        guard index < bytes.count else { return nil }
        let open = index + 1
        var close = open
        while close < bytes.count, bytes[close] != quote { close += 1 }
        guard close < bytes.count else { return nil }
        return Swift.String(decoding: bytes[open..<close], as: Swift.UTF8.self)
    }
}

extension Package.Manifest.Clause.Declared: Swift.Hashable {}
