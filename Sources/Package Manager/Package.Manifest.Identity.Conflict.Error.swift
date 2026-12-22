public import Package_Manager_Model

extension Package.Manifest.Identity.Conflict {

    // UNFROZEN: a list of failures, which grows as the package does.
    public enum Error: Swift.Error, Swift.Equatable {

        case resolved(document: Swift.String)
    }
}

extension Package.Manifest.Identity.Conflict.Error: Swift.Hashable {}
