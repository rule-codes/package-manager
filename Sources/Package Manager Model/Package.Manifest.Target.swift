public import Path

extension Package.Manifest {

    public struct Target: Swift::Sendable, Swift::Hashable {

        public let name: Package::Target.Name

        public let kind: Kind

        public let dependencies: [Dependency]

        public let path: Path::Path?

        /// The conditions of those `dependencies` that apply only on some platforms or under some of
        /// the package's traits.
        public let conditions: [Dependency: Package.Manifest.Condition]

        public init(
            name: Package::Target.Name,
            kind: Kind,
            dependencies: [Dependency] = [],
            path: Path::Path? = nil,
            conditions: [Dependency: Package.Manifest.Condition] = [:]
        ) {
            self.name = name
            self.kind = kind
            self.dependencies = dependencies
            self.path = path
            self.conditions = conditions
        }
    }
}
