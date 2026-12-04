extension Package.Manifest.Product {

    public enum Kind: Swift::Sendable, Swift::Hashable {

        case library(Linkage)

        case executable

        case plugin
    }
}
