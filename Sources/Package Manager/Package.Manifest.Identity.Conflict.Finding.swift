public import Package_Manager_Model

extension Package.Manifest.Identity.Conflict {

    // UNFROZEN: a record still being designed, which gains fields.
    public struct Finding: Swift.Sendable, Swift.Equatable {
        public let identity: Swift.String
        public let entries: [Entry]
        public let disposition: Disposition

        public init(identity: Swift.String, entries: [Entry], disposition: Disposition) {
            self.identity = identity
            self.entries = entries
            self.disposition = disposition
        }
    }
}

extension Package.Manifest.Identity.Conflict.Finding: Swift.Hashable {}
