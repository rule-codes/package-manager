public import File_System
public import Package_Manager_Model

extension Package.Build {

    @frozen public struct Retention {
        public var idle: Swift.Duration

        public init(idle: Swift.Duration) {
            self.idle = idle
        }
    }
}

extension Package.Build.Retention {

    public func verdict(
        of folder: File.Directory,
        age: Swift.Duration,
        uses: some Swift.Sequence<Swift.String>
    ) -> Verdict {
        let root = folder.path.string
        let inside = root.hasSuffix("/") ? root : root + "/"
        if let use = uses.first(where: { $0 == root || $0.hasPrefix(inside) }) {
            return .keep(.used(by: use))
        }
        guard age >= idle else { return .keep(.recent(age)) }
        return .remove
    }
}

extension Package.Build.Retention: Swift.Equatable {}
extension Package.Build.Retention: Swift.Hashable {}
