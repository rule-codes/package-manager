extension Package.Dependency.Evaluation {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Trait: Swift::Sendable, Swift::Hashable {

        public let name: Swift::String

        public let condition: Package.Manifest.Condition?

        public init(name: Swift::String, condition: Package.Manifest.Condition? = nil) {
            self.name = name
            self.condition = condition
        }
    }
}
