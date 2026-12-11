extension Package.Manifest.Product {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Linkage: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {

        case `static`

        case `dynamic`

        case automatic
    }
}

#if !hasFeature(Embedded)
    extension Package.Manifest.Product.Linkage: Codable {}
#endif
