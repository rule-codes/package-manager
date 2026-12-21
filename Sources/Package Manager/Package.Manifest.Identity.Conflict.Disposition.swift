public import Package_Manager_Model

extension Package.Manifest.Identity.Conflict {

    // UNFROZEN: a list of kinds, which grows as the package does.
    public enum Disposition: Swift.Sendable, Swift.Hashable {
        case fatal
        case stalePin
    }
}
