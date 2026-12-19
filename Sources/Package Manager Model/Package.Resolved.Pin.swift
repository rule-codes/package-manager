extension Package.Resolved {

    // UNFROZEN: a record of what SwiftPM writes, which gains fields as SwiftPM does.
    public struct Pin: Swift::Sendable, Swift::Hashable {

        public let identity: Package.Resolution.Reference.Identity

        public let location: Swift::String

        public let kind: Package.Resolution.Reference.Kind

        public let state: Package.Resolved.Pin.State

        public init(
            identity: Package.Resolution.Reference.Identity,
            location: Swift::String,
            kind: Package.Resolution.Reference.Kind,
            state: Package.Resolved.Pin.State
        ) {
            self.identity = identity
            self.location = location
            self.kind = kind
            self.state = state
        }
    }
}
