extension Package.Manifest.Product {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Kind: Swift::Sendable, Swift::Hashable {

        case library(Linkage)

        case executable

        case plugin
    }
}
