public import Cardinal

extension Package {

    // UNFROZEN: a record of what SwiftPM writes, which gains fields as SwiftPM does.
    public struct Resolved: Swift::Sendable, Swift::Hashable {

        public let version: Cardinal

        public let pins: [Package.Resolved.Pin]

        public init(version: Cardinal, pins: [Package.Resolved.Pin] = []) {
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
