extension Package.Dependency.Source {
    @frozen public enum Kind: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {
        case path
        case url
        case registry
    }
}

extension Package.Dependency.Source.Kind {
    public init(_ source: Package.Dependency.Source) {
        switch source {
        case .path: self = .path
        case .url: self = .url
        case .registry: self = .registry
        }
    }
}

extension Package.Dependency.Source {
    public var kind: Kind { .init(self) }
}

#if !hasFeature(Embedded)
    extension Package.Dependency.Source.Kind: Codable {}
#endif
