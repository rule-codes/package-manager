import Foundation

enum Fixture {

    struct Failure: Swift.Error {
        let underlying: any Swift.Error
    }

    static func make() throws(Failure) -> (root: Swift.String, package: Swift.String, scratch: Swift.String) {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let package = root.appending(path: "fixture")
        let scratch = root.appending(path: "scratch")
        do {
            try FileManager.default.createDirectory(at: package, withIntermediateDirectories: true)
            try Data(
                """
                // swift-tools-version: 6.4
                import PackageDescription

                let package = Package(name: "fixture")
                """.utf8
            ).write(to: package.appending(path: "Package.swift"))
        } catch {
            throw Failure(underlying: error)
        }
        return (root.path, package.path, scratch.path)
    }

    static func files(in path: Swift.String) -> [Swift.String] {
        let names: [Swift.String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: path)
        } catch {
            return []
        }
        return names.sorted().map { path + "/" + $0 }
    }

    static func remove(_ path: Swift.String) {
        do {
            try FileManager.default.removeItem(atPath: path)
        } catch {}
    }

    static func exists(_ path: Swift.String) -> Bool {
        FileManager.default.fileExists(atPath: path)
    }

    static func write(_ text: Swift.String, to path: Swift.String) -> Bool {
        FileManager.default.createFile(atPath: path, contents: Data(text.utf8))
    }

    static func directory(at path: Swift.String) -> Bool {
        do {
            try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: true)
            return true
        } catch {
            return false
        }
    }

    static func write(_ bytes: [UInt8], to path: Swift.String) -> Bool {
        FileManager.default.createFile(atPath: path, contents: Data(bytes))
    }

    static func date(_ path: Swift.String, seconds: Swift.Int) -> Bool {
        do {
            let date = Date(timeIntervalSince1970: TimeInterval(seconds))
            try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: path)
            return true
        } catch {
            return false
        }
    }

    static func link(
        at path: Swift.String,
        running commands: Swift.String,
        file: Swift.String = #filePath
    ) throws(Failure) {
        let script = URL(fileURLWithPath: file)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Fixtures/Script/script")
        do {
            try Data(commands.utf8).write(to: URL(fileURLWithPath: path + ".sh"))
            try FileManager.default.createSymbolicLink(atPath: path, withDestinationPath: script.path)
        } catch {
            throw Failure(underlying: error)
        }
    }

    static func replay(file: Swift.String = #filePath) -> (root: Swift.String, package: Swift.String)? {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let package = root.appending(path: "replay")
        let fixture = URL(fileURLWithPath: file)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "Fixtures/Replay")
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: fixture, to: package)
        } catch {
            return nil
        }
        return (root.path, package.path)
    }

    static func replace(_ old: Swift.String, with new: Swift.String, in path: Swift.String) -> Bool {
        guard let data = FileManager.default.contents(atPath: path) else { return false }
        let text = Swift.String(decoding: data, as: UTF8.self)
        guard text.contains(old) else { return false }
        return FileManager.default.createFile(atPath: path, contents: Data(text.replacing(old, with: new).utf8))
    }

    static func output(of path: Swift.String, _ arguments: [Swift.String] = []) -> Swift.String? {
        let process = Foundation.Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = pipe
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return Swift.String(decoding: data, as: UTF8.self)
    }
}
