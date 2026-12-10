public import Package_Manager_Model

extension Package.Manifest.Redirection {

    @frozen public enum Error: Swift.Error, Swift.Sendable, Swift.Equatable {

        case dependencyNotDeclaredByURL(identity: Swift.String)

        case composedClauseAbsent(planned: Swift.String)
    }
}
