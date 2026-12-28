internal import Path

extension Package.Dependency {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Evaluation: Swift::Sendable, Swift::Hashable {

        public let source: Source

        public let products: [Package.Product.Name]

        public let traits: [Trait]

        public init(
            source: Source,
            products: [Package.Product.Name] = [],
            traits: [Trait] = []
        ) {
            self.source = source
            self.products = products
            self.traits = traits
        }
    }
}

extension Package.Dependency.Evaluation {

    public var identity: Identity { source.identity }

    public var requirement: Package.Requirement? { source.requirement }
}

#if !hasFeature(Embedded)
    extension Package.Dependency.Evaluation: Decodable {
        public init(from decoder: any Decoder) throws {
            try self.init(Package.Manifest.Evaluation._DependencyWire(from: decoder))
        }
    }

    extension Package.Dependency.Evaluation {

        internal init(
            _ wire: Package.Manifest.Evaluation._DependencyWire
        ) throws(DecodingError) {
            switch (wire.fileSystem, wire.sourceControl, wire.registry) {
            case (let records?, nil, nil):
                let record = try Package.Manifest.Evaluation._exactlyOne(records, "fileSystem")
                self.init(
                    source: .fileSystem(
                        identity: try Package.Manifest.Evaluation._identity(record.identity, "fileSystem"),
                        path: record.path.string
                    ),
                    traits: Package.Manifest.Evaluation._traits(record.traits)
                )

            case (nil, let records?, nil):
                let record = try Package.Manifest.Evaluation._exactlyOne(records, "sourceControl")
                self.init(
                    source: .sourceControl(
                        identity: try Package.Manifest.Evaluation._identity(record.identity, "sourceControl"),
                        location: try .init(record.location),
                        requirement: try Package.Manifest.Evaluation._requirement(record.requirement, "sourceControl")
                    ),
                    traits: Package.Manifest.Evaluation._traits(record.traits)
                )

            case (nil, nil, let records?):
                let record = try Package.Manifest.Evaluation._exactlyOne(records, "registry")
                guard !record.identity.isEmpty else {
                    throw Package.Manifest.Evaluation._corrupt("registry.identity is empty")
                }
                self.init(
                    source: .registry(
                        identity: try Package.Manifest.Evaluation._registry(record.identity),
                        requirement: try Package.Manifest.Evaluation._requirement(record.requirement, "registry")
                    ),
                    traits: Package.Manifest.Evaluation._traits(record.traits)
                )

            case (nil, nil, nil):
                throw Package.Manifest.Evaluation._corrupt(
                    "Dependency record matched none of fileSystem/sourceControl/registry"
                )

            default:
                throw Package.Manifest.Evaluation._corrupt(
                    "Dependency record is ambiguous — more than one of fileSystem/sourceControl/registry is present"
                )
            }
        }
    }
#endif

extension Package.Dependency.Evaluation {

    public typealias Identity = Tagged<Package.Dependency.Evaluation, Swift::String>
}
