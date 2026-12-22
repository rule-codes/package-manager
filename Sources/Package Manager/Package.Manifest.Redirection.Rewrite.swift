public import Package_Manager_Model

extension Package.Manifest.Redirection {

    // UNFROZEN: a record still being designed, which gains fields.
    public struct Rewrite: Swift.Sendable, Swift.Equatable {

        public let source: Swift.String

        public let declared: Swift.String

        public let planned: Swift.String

        public init(
            source: Swift.String,
            declared: Swift.String,
            planned: Swift.String
        ) {
            self.source = source
            self.declared = declared
            self.planned = planned
        }
    }
}

extension Package.Manifest.Redirection.Rewrite: Swift.Hashable {}
