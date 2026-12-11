public import Package_Manager_Model

extension Package.Build.Replay {

    // UNFROZEN: a list of kinds, which grows as the package does.
    public enum Refusal: Sendable, Equatable, Hashable {

        case unlisted(path: Swift.String)

        case interface(module: Swift.String)

        case unlinked(product: Swift.String)
    }
}
