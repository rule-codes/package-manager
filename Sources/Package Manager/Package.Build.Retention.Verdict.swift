public import Package_Manager_Model

extension Package.Build.Retention {

    @frozen public enum Verdict: Swift.Equatable {
        case remove
        case keep(Keep)
    }
}

extension Package.Build.Retention.Verdict: Swift.Hashable {}
