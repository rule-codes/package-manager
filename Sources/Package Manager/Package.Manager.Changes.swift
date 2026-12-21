public import Package_Manager_Model

extension Package.Manager {

    @frozen public enum Changes: Swift.Sendable, Swift.Hashable {

        case kept

        case discarded
    }
}
