extension Package.Manifest {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Product: Swift::Sendable, Swift::Hashable {

        public let name: Package.Product.Name

        public let kind: Kind

        public let targets: [Package.Target.Name]

        public init(
            name: Package.Product.Name,
            kind: Kind,
            targets: [Package.Target.Name]
        ) {
            self.name = name
            self.kind = kind
            self.targets = targets
        }
    }
}
