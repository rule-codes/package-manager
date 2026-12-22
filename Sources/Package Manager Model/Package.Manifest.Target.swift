public import Path

extension Package.Manifest {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Target: Swift::Sendable, Swift::Hashable {

        public let name: Package.Target.Name

        public let kind: Kind

        public let dependencies: [Dependency]

        public let path: Path::Path?

        public let exclude: [Swift::String]

        public let sources: [Swift::String]?

        public let conditions: [Dependency: Package.Manifest.Condition]

        public let settings: [Package.Manifest.Condition]

        public init(
            name: Package.Target.Name,
            kind: Kind,
            dependencies: [Dependency] = [],
            path: Path::Path? = nil,
            exclude: [Swift::String] = [],
            sources: [Swift::String]? = nil,
            conditions: [Dependency: Package.Manifest.Condition] = [:],
            settings: [Package.Manifest.Condition] = []
        ) {
            self.name = name
            self.kind = kind
            self.dependencies = dependencies
            self.path = path
            self.exclude = exclude
            self.sources = sources
            self.conditions = conditions
            self.settings = settings
        }
    }
}
