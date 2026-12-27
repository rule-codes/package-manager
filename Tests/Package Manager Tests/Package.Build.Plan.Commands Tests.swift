import Byte
import File_System
import MessagePack
import Package_Manager_Model
import Testing

@testable import Package_Manager

extension `Package.Manager Tests` {

    @Suite
    struct `Commands Test` {

        static func store(_ values: MessagePack.Value...) throws -> [Byte] {
            try values.flatMap { value in try value.bytes }
        }

        static func strings(_ texts: Swift.String...) -> MessagePack.Value {
            .array(texts.map { .string($0) })
        }

        static func argument(_ text: Swift.String) -> MessagePack.Value {
            .array([.integer(0), .binary(text.utf8.map { Byte(bitPattern: $0) })])
        }

        static let compile = ["builtin-SwiftDriver", "--", "swiftc"]

        static func read(_ values: MessagePack.Value...) throws -> [[Swift.String]]? {
            let last: MessagePack.Value = .array(compile.map { .string($0) })
            return Package.Build.Plan.commands(in: try (values + [last]).flatMap { value in try value.bytes })
        }

        @Test
        func `a link and a signature give the arguments that follow their names`() throws {
            let arguments: MessagePack.Value = .array([Self.argument("clang"), Self.argument("-o")])
            for name in ["Ld", "CodeSign"] {
                let read = try Self.read(Self.strings(name, "/tool"), .string("one"), .string("two"), arguments)
                #expect(read == [["clang", "-o"], Self.compile])
            }
        }

        @Test
        func `what is no command is passed over, and the command after it is read`() throws {
            let others: [[MessagePack.Value]] = [
                [.integer(1)],
                [Self.strings("Ld")],
                [Self.strings("Touch", "/tool")],
                [.array([.string("Ld"), .integer(1)])],
                [Self.strings("Ld", "/tool"), .integer(1)],
                [Self.strings("Ld", "/tool"), .array([])],
                [Self.strings("Ld", "/tool"), .array([.string("clang")])],
                [Self.strings("Ld", "/tool"), .array([.array([.integer(0), .string("clang")])])],
            ]
            for other in others {
                let bytes = try (other + [.array(Self.compile.map { .string($0) })]).flatMap { value in try value.bytes }
                #expect(Package.Build.Plan.commands(in: bytes) == [Self.compile], "\(other)")
            }
        }

        @Test
        func `a command inside an array that is no command is read`() throws {
            let inner: MessagePack.Value = .array(Self.compile.map { .string($0) })
            #expect(try Self.read(.array([inner, .integer(1)])) == [Self.compile, Self.compile])
            #expect(try Self.read(Self.strings("Ld", "/tool"), .array([inner])) == [Self.compile, Self.compile])
        }

        @Test
        func `a store that is cut off has no commands`() throws {
            let whole = try Self.store(.array(Self.compile.map { .string($0) }))
            #expect(Package.Build.Plan.commands(in: whole) == [Self.compile])
            #expect(Package.Build.Plan.commands(in: whole.dropLast()) == nil)
            #expect(Package.Build.Plan.commands(in: []) == [])
        }

        @Test
        func `a link whose last argument is missing is no command`() throws {
            let whole = try Self.store(Self.strings("Ld", "/tool"), .array([Self.argument("clang"), .array([.integer(0), .integer(1)])]))
            #expect(Package.Build.Plan.commands(in: whole) == [])
        }

        @Test
        func `an array that claims more than it holds is no command`() {
            let largest = [0xdd, 0xff, 0xff, 0xff, 0xff].map { Byte(bitPattern: $0) }
            #expect(Package.Build.Plan.commands(in: largest) == [])
        }

        @Test
        func `a listed path is read without its quotes and escapes`() {
            #expect(Package.Build.Plan.unescaped(#""/a b.swift""#) == "/a b.swift")
            #expect(Package.Build.Plan.unescaped("'/a b.swift'") == "/a b.swift")
            #expect(Package.Build.Plan.unescaped("\"") == "\"")
            #expect(Package.Build.Plan.unescaped("\"/a") == "\"/a")
            #expect(Package.Build.Plan.unescaped("/a'") == "/a'")
            #if !os(Windows)
                #expect(Package.Build.Plan.unescaped(#"/a\ \\b.swift"#) == #"/a \b.swift"#)
            #endif
        }
    }
}

extension `Package.Manager Tests`.`Commands Test` {

    @Test
    func `a command line without a module or an output is no step`() throws {
        let plan = Package.Build.Plan(
            commands: [
                [],
                Self.compile,
                ["builtin-SwiftDriver", "--"],
                ["builtin-SwiftDriver", "-module-name", "Value"],
                ["codesign"],
                ["ld", "-o"],
                ["ld", "/tool"],
            ],
            directory: try File.Directory(validating: "/package")
        )

        #expect(plan.compiles.isEmpty)
        #expect(plan.links.isEmpty)
        #expect(plan.signatures.isEmpty)
    }

    @Test
    func `a compile runs in its working directory, and in the package without a usable one`() throws {
        let package = try File.Directory(validating: "/package")
        func directory(_ rest: [Swift.String]) -> File.Directory? {
            let command = Self.compile + ["-module-name", "Value"] + rest
            return Package.Build.Plan(commands: [command], directory: package).compiles["Value"]?.directory
        }

        #expect(directory(["-working-directory", "/work"]) == (try File.Directory(validating: "/work")))
        #expect(directory(["-working-directory", ""]) == package)
        #expect(directory([]) == package)
    }

    @Test
    func `the product is the first link of its name in the products of a configuration`() throws {
        let outputs = ["", "tool", "/z/Products/Debug/tool", "/b/Products/Debug/tool", "/a/Objects/Debug/tool", "/a/Products/Debug/other"]
        let plan = Package.Build.Plan(
            commands: outputs.map { ["ld", "-o", $0] },
            directory: try File.Directory(validating: "/package")
        )

        #expect(plan.output(of: "tool") == "/b/Products/Debug/tool")
        #expect(plan.output(of: "absent") == nil)
    }

    @Test
    func `the merge of a compile is the first link whose file list lies beside its output map`() throws {
        let directory = try File.Directory(validating: "/package")
        let plan = Package.Build.Plan(
            commands: [
                ["ld", "-filelist", "/objects/Value.LinkFileList", "-o", "/b"],
                ["ld", "-filelist", "/objects/Value.LinkFileList", "-o", "/a"],
                ["ld", "@/other/tool.LinkFileList", "-o", "/0"],
                ["ld", "-o", "/1"],
            ],
            directory: directory
        )

        #expect(plan.merge(of: .init(directory: directory, arguments: ["-output-file-map", "/objects/map.json"])) == plan.links["/a"])
        #expect(plan.merge(of: .init(directory: directory, arguments: ["-output-file-map", "/absent/map.json"])) == nil)
        #expect(plan.merge(of: .init(directory: directory, arguments: [])) == nil)
    }

    @Test
    func `a path that is none or names nothing does not resolve and has no contents`() {
        for path in ["", "/absent/file"] {
            #expect(Package.Build.Plan.resolved(path) == nil)
            #expect(Package.Build.Plan.contents(named: path) == nil)
        }
    }
}
