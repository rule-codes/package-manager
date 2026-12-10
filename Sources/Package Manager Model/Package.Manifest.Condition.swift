extension Package.Manifest {

    @frozen public struct Condition: Swift::Sendable, Swift::Hashable {

        public let platforms: [Swift::String]

        public let traits: Swift::Set<Swift::String>?

        public init(
            platforms: [Swift::String] = [],
            traits: Swift::Set<Swift::String>? = nil
        ) {
            self.platforms = platforms
            self.traits = traits
        }
    }
}
