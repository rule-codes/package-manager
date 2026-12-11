extension Package.Manifest {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Trait: Swift::Sendable, Swift::Hashable {

        public let name: Swift::String

        public let enabledTraits: [Swift::String]

        public init(name: Swift::String, enabledTraits: [Swift::String] = []) {
            self.name = name
            self.enabledTraits = enabledTraits
        }
    }
}
