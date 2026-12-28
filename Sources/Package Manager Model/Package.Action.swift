extension Package {

    public enum Action: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {
        case build

        case test

        case run

        case package
    }
}

extension Package.Action {

    public init?(words: [Swift::String]) {
        guard let invoked = words.first else { return nil }
        let name =
            if let slash = invoked.lastIndex(of: "/") {
                Swift::String(invoked[invoked.index(after: slash)...])
            } else {
                invoked
            }
        if name == "swift" {
            guard words.count >= 2, let action = Self(rawValue: words[1]) else { return nil }
            self = action
        } else {
            guard name.hasPrefix("swift-"), let action = Self(rawValue: Swift::String(name.dropFirst("swift-".count))) else {
                return nil
            }
            self = action
        }
    }
}
