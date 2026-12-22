internal import File_System
public import Package_Manager_Model

extension Package.Build {

    @frozen public enum Configuration: Sendable, Equatable, Hashable {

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

    internal var directory: File.Path.Component {
        switch self {
        case .debug: File.Path.Component(unchecked: "Debug")
        case .release: File.Path.Component(unchecked: "Release")
        }
    }
}
