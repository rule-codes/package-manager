internal import File_System
internal import Package_Manager_Model

extension Package.Manager {

    internal enum Entry: Swift.String {
        case manifest = "Package.swift"
        case scratch = ".build"
        case checkouts
        case state = "workspace-state.json"
        case out
        case intermediates = "Intermediates.noindex"
        case data = "XCBuildData"
        case history = "prior-build-descriptions.txt"
        case debug = "Debug"
        case release = "Release"
        case store = "task-store.msgpack"
    }
}

extension Package.Manager.Entry {

    internal var component: File.Path.Component { File.Path.Component(unchecked: rawValue) }
}
