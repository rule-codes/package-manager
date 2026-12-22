public import Package_Manager_Model

extension Package.Manager {

    @frozen public enum Changes: Swift.Hashable {

        case kept

        case discarded
    }
}
