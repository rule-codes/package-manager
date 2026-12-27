public import File_System
public import Package

extension Package {

    public struct Root: Swift::Sendable, Swift::Hashable {

        public let directory: File.Directory

        public init(directory: File.Directory) {
            self.directory = directory
        }
    }
}

extension Package.Root {

    public init?(containing directory: File.Directory) {
        var folder = directory
        while !folder[file: File.Path.Component(unchecked: "Package.swift")].stat.isFile {
            guard let parent = folder.parent, parent != folder else { return nil }
            folder = parent
        }
        self.init(directory: folder)
    }
}
