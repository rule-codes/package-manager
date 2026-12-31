#if SwiftSyntax
    extension Package.Manifest.Declaration.Edge {

        // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
        public enum Reference: Swift::Sendable, Swift::Hashable {
            case target(Swift::String)
            case product(Swift::String, package: Swift::String)
        }
    }
#endif
