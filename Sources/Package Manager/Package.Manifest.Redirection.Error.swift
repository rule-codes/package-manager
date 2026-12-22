public import Package_Manager_Model

extension Package.Manifest.Redirection {

    // UNFROZEN: a list of failures, which grows as the package does.
    public enum Error: Swift.Error, Swift.Equatable {

        case dependencyNotDeclaredByURL(identity: Swift.String)

        case composedClauseAbsent(planned: Swift.String)
    }
}

extension Package.Manifest.Redirection.Error: Swift.Hashable {}
