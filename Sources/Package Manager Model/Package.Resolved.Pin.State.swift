extension Package.Resolved.Pin {

    // UNFROZEN: a record of what SwiftPM writes, which gains fields as SwiftPM does.
    public struct State: Swift::Sendable, Swift::Hashable {

        public let revision: Swift::String

        public let origin: Package.Resolution.Checkout.Pin?

        public init(revision: Swift::String, origin: Package.Resolution.Checkout.Pin? = nil) {
            self.revision = revision
            self.origin = origin
        }
    }
}
