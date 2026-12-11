extension Package.Resolution {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Reference: Swift::Sendable, Swift::Hashable {

        public let identity: Package.Resolution.Reference.Identity

        public let kind: Package.Resolution.Reference.Kind

        public let location: Swift::String

        public let name: Swift::String

        public init(
            identity: Package.Resolution.Reference.Identity,
            kind: Package.Resolution.Reference.Kind,
            location: Swift::String,
            name: Swift::String
        ) {
            self.identity = identity
            self.kind = kind
            self.location = location
            self.name = name
        }
    }
}

extension Package.Resolution.Reference {

    public typealias Identity = Tagged<Package.Resolution.Reference, Swift::String>
}
