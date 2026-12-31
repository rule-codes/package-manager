#if SwiftSyntax
    public import SwiftSyntax

    extension Package.Manifest.Declaration {

        // UNFROZEN: a record of what a manifest writes, which gains fields as SwiftPM does.
        public struct Product: Swift::Sendable, Swift::Hashable {
            public let name: Swift::String
            public let targets: [Swift::String]
            public let position: AbsolutePosition
            public let dynamic: Swift::Bool
        }
    }
#endif
