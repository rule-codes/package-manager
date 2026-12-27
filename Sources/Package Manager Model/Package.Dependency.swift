public import URI

extension Package {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Dependency: Swift::Sendable, Swift::Hashable {

        public let source: Source

        public let name: Package.Name

        public let products: [Product.Name]

        public let traits: [Swift::String]

        public init(source: Source, name: Package.Name, products: [Product.Name], traits: [Swift::String] = []) {
            self.source = source
            self.name = name
            self.products = products
            self.traits = traits
        }
    }
}
