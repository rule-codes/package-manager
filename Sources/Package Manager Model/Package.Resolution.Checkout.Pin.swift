extension Package.Resolution.Checkout {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Pin: Swift::Sendable, Swift::Hashable {

        case branch(Swift::String)

        case version(Version.Semantic)
    }
}
