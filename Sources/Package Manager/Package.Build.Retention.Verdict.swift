public import Package_Manager_Model

extension Package.Build.Retention {

    @frozen public enum Verdict: Swift.Equatable, Swift.Sendable {
        case remove
        case keep(Keep)
    }
}
