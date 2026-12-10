extension Package.Manifest.Product {

    @frozen public enum Kind: Swift::Sendable, Swift::Hashable {

        case library(Linkage)

        case executable

        case plugin
    }
}
