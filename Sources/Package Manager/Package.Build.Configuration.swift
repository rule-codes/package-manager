public import Package_Manager_Model

extension Package.Build {

    @frozen public enum Configuration: Equatable, Hashable {

        case debug

        case release
    }
}

extension Package.Build.Configuration {

    internal var name: Swift.String {
        switch self {
        case .debug: "debug"
        case .release: "release"
        }
    }

    internal var products: Package.Manager.Entry {
        switch self {
        case .debug: .debug
        case .release: .release
        }
    }
}
