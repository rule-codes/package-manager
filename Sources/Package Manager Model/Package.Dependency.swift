public import URI

extension Package {

    @frozen public struct Dependency: Swift::Sendable, Swift::Hashable {

        public let source: Source

        public let name: Package.Name

        public let products: [Product.Name]

        public init(source: Source, name: Package.Name, products: [Product.Name]) {
            self.source = source
            self.name = name
            self.products = products
        }
    }
}
