extension Package {

    // UNFROZEN: a record of what SwiftPM writes, which gains fields as SwiftPM does.
    public struct Resolved: Swift::Sendable, Swift::Hashable {

        public let version: Swift::Int

        public let pins: [Package.Resolved.Pin]

        public init(version: Swift::Int, pins: [Package.Resolved.Pin] = []) {
            self.version = version
            self.pins = pins
        }
    }
}

extension Package.Resolved {

    public func pin(for identity: Package.Resolution.Reference.Identity) -> Package.Resolved.Pin? {
        pins.first { $0.identity == identity }
    }
}
