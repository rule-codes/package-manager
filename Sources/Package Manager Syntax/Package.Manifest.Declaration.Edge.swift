#if SwiftSyntax
    public import SwiftSyntax

    extension Package.Manifest.Declaration {

        // UNFROZEN: a record of what a manifest writes, which gains fields as SwiftPM does.
        public struct Edge: Swift::Sendable, Swift::Hashable {
            public internal(set) var reference: Reference
            public let traits: [Swift::String]
            public let position: AbsolutePosition
        }
    }

    extension Package.Manifest.Declaration.Edge {
        public var gated: Swift::Bool { !traits.isEmpty }
    }
#endif
