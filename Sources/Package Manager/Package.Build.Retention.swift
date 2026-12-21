public import Package_Manager_Model

extension Package.Build {

    @frozen public struct Retention: Swift.Sendable {
        public var idle: Swift.Duration

        public init(idle: Swift.Duration) {
            self.idle = idle
        }
    }
}

extension Package.Build.Retention {

    public func verdict(
        of folder: Swift.String,
        age: Swift.Duration,
        uses: some Swift.Sequence<Swift.String>
    ) -> Verdict {
        let inside = folder.hasSuffix("/") ? folder : folder + "/"
        if let use = uses.first(where: { $0 == folder || $0.hasPrefix(inside) }) {
            return .keep(.used(by: use))
        }
        guard age >= idle else { return .keep(.recent(age)) }
        return .remove
    }
}
