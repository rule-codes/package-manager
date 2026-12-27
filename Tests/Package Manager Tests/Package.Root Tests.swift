import File_System
import File_System_Test_Support
import Package
import Package_Manager
import Path
import Testing

@Suite struct `Package.Root Tests` {
    private static func manifest(in folder: File.Directory) throws {
        try File.System.Create.Directory.create(at: folder.path, intermediates: .created)
        let manifest = File.Path.Component(unchecked: "Package.swift")
        try File(folder[file: manifest].path).write.atomic([Byte(bitPattern: 10)].span)
    }

    private static func check(_ base: File.Path) throws {
        let root = File.Directory(base / "sample")
        let nested = File.Directory(root.path / "Sources" / "Sample")
        try File.System.Create.Directory.create(at: nested.path, intermediates: .created)
        try manifest(in: root)
        let found = Package.Root(containing: nested)
        let own = Package.Root(containing: root)
        #expect(found?.directory == root)
        #expect(own?.directory == root)
    }

    @Test func `the nearest folder with a manifest above a folder is its root`() throws {
        try File.Directory.temporary { dir in
            try Self.check(dir.path)
        }
    }

    @Test func `a folder below no manifest has no root`() throws {
        try File.Directory.temporary { dir in
            let found = Package.Root(containing: File.Directory(dir.path))
            #expect(found == nil)
        }
    }
}
