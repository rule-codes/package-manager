public import File_System
public import Package_Manager_Model
import Path

extension Package.Manager {

    @frozen public struct Materialized {
    }
}

extension Package.Manager {

    public var materialized: Materialized { .init() }
}

extension Package.Manager.Materialized {

    public func source(
        of dependency: Package.Resolution.Dependency,
        at directory: File.Directory,
        scratch: Swift.String? = nil
    ) throws(Package.Manager.Error) -> File.Path {
        switch dependency.state {
        case .sourceControlCheckout:
            let checkouts = try Package.Manager.scratch(scratch, in: directory) / File.Path.Component(unchecked: "checkouts")
            do throws(File.Path.Component.Error) {
                return (checkouts / (try File.Path.Component(dependency.subpath))).path
            } catch {
                throw .state
            }

        case .fileSystem(let path), .edited(let path, _):
            return path
        }
    }
}

extension Package.Manager {
    static func scratch(_ scratch: Swift.String?, in directory: File.Directory) throws(Package.Manager.Error) -> File.Directory {
        guard let scratch else { return directory / File.Path.Component(unchecked: ".build") }
        do throws(File.Path.Error) {
            return File.Directory(try File.Path(scratch))
        } catch {
            throw .state
        }
    }
}

extension Package.Manager.Materialized: Swift.Equatable {}
extension Package.Manager.Materialized: Swift.Hashable {}
