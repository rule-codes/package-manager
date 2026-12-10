extension Package.Manifest.Product {

    @frozen public enum Linkage: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {

        case `static`

        case `dynamic`

        case automatic
    }
}

#if !hasFeature(Embedded)
    extension Package.Manifest.Product.Linkage: Codable {}
#endif
