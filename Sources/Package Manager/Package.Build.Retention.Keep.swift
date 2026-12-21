public import Package_Manager_Model

extension Package.Build.Retention {

    @frozen public enum Keep: Swift.Equatable, Swift.Sendable {
        case used(by: Swift.String)
        case recent(Swift.Duration)
    }
}
