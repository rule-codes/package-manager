extension Package.Manifest.Product {

    /// How a library product is linked: the `type:` of SwiftPM's `.library(name:type:targets:)`.
    public enum Linkage: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {

        case `static`

        case `dynamic`

        case automatic
    }
}

#if !hasFeature(Embedded)
    /// A linkage is coded as its SwiftPM spelling: `"static"`, `"dynamic"` or `"automatic"`.
    extension Package.Manifest.Product.Linkage: Codable {}
#endif
