extension Package.Manifest {

    @frozen public struct Trait: Swift::Sendable, Swift::Hashable {

        public let name: Swift::String

        public let enabledTraits: [Swift::String]

        public init(name: Swift::String, enabledTraits: [Swift::String] = []) {
            self.name = name
            self.enabledTraits = enabledTraits
        }
    }
}
