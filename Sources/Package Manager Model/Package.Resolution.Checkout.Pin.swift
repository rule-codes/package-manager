extension Package.Resolution.Checkout {

    @frozen public enum Pin: Swift::Sendable, Swift::Hashable {

        case branch(Swift::String)

        case version(Version.Semantic)
    }
}
