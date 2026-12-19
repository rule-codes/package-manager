extension Package.Resolved.Pin {

    // UNFROZEN: a record of what SwiftPM writes, which gains fields as SwiftPM does.
    public struct State: Swift::Sendable, Swift::Hashable {

        public let revision: Swift::String

        public let resolvedFrom: Package.Resolution.Checkout.Pin?

        public init(revision: Swift::String, resolvedFrom: Package.Resolution.Checkout.Pin? = nil) {
            self.revision = revision
            self.resolvedFrom = resolvedFrom
        }
    }
}
