public import Git

extension Package.Resolution {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Checkout: Swift::Sendable, Swift::Hashable {

        public let revision: Git.Object.ID

        public let pin: Package.Resolution.Checkout.Pin

        public init(revision: Git.Object.ID, pin: Package.Resolution.Checkout.Pin) {
            self.revision = revision
            self.pin = pin
        }
    }
}
