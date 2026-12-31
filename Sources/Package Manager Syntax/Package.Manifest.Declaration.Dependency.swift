#if SwiftSyntax
    public import Git
    public import Path
    public import SwiftSyntax

    extension Package.Manifest.Declaration {

        // UNFROZEN: a record of what a manifest writes, which gains fields as SwiftPM does.
        public struct Dependency: Swift::Sendable, Swift::Hashable {
            public let address: Address
            public let name: Swift::String?
            public let traits: Swift::Bool
            public let requested: Swift::Set<Swift::String>
            public let position: AbsolutePosition
        }
    }

    extension Package.Manifest.Declaration.Dependency {
        public var identity: Swift::String { address.identity }

        public var location: Git.Remote.Location? { address.location }

        public var path: Path::Path? { address.path }
    }
#endif
