public import Package_Manager_Model

extension Package.Manifest.Clause {

    /// What a `.package(…)` clause declares, read from its text by argument label: the first quoted text after
    /// `url:`, `path:` or `branch:`.
    public struct Declared: Swift.Sendable, Swift.Equatable {

        /// The text of the clause.
        public let text: Swift.String

        public init(_ text: Swift.String) {
            self.text = text
        }
    }
}

extension Package.Manifest.Clause.Declared {

    /// The `url:` argument, or nil when there is none or it is not a location.
    public var url: Package.Manifest.Dependency.Location? {
        quoted(after: "url:").flatMap { Package.Manifest.Dependency.Location($0) }
    }

    // swift-linter:disable:next raw concept
    // REASON: a .package(path:) argument as a manifest spells it, usually relative, read back and never opened here; looked at Path::Path, which refuses the empty text a clause may hold, and Package.Dependency.Source.path, which holds this same text raw in Package_Manager_Model.
    /// The `path:` argument, as the manifest spells it.
    public var path: Swift.String? {
        quoted(after: "path:")
    }

    /// The `branch:` argument.
    public var branch: Swift.String? {
        quoted(after: "branch:")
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
