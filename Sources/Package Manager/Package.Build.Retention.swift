public import File_System
public import Package_Manager_Model
import Path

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
        let root = folder.path.portable
        let inside = root.hasSuffix("/") ? root : root + "/"
        let holds = { (use: Swift.String) in
            let path = Self.portable(use)
            return path == root || path.hasPrefix(inside)
        }
        if let use = uses.first(where: holds) {
            return .keep(.used(by: use))
        }
        guard age >= idle else { return .keep(.recent(age)) }
        return .remove
    }

    static func portable(_ use: Swift.String) -> Swift.String {
        do throws(Path.Error) {
            return try Path(validating: use).portable
        } catch {
            return use
        }
    }
}

extension Package.Build.Retention: Swift.Equatable {}
extension Package.Build.Retention: Swift.Hashable {}
