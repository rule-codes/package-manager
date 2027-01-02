#if SwiftSyntax
    extension Package.Manifest.Published {

        // UNFROZEN: a list of failures, which grows as the package does.
        public enum Error: Swift::Error, Swift::Hashable {

            case unread(shape: Swift::String)

            case unversioned(dependency: Swift::String)
        }
    }
#endif
