public import Package_Manager_Model

extension Package.Manifest.Dependency {

    @frozen public struct Location: Swift.Sendable, Swift.Hashable {

        public let text: Swift.String

        public init?(_ text: some Swift.StringProtocol) {
            guard !text.allSatisfy(\.isWhitespace) else { return nil }
            self.text = Swift.String(text)
        }
    }
}
