#if !os(Windows)
    import Byte
    import File_System
    import MessagePack
    import Package_Manager
    import Package_Manager_Model
    import Process
    import Testing

    extension `Package.Manager Tests` {

        @Suite
        struct `Store Test` {

            static let data = "/.build/out/Intermediates.noindex/XCBuildData"

            static func compile(_ module: Swift.String) -> [Swift.String] {
                ["builtin-SwiftDriver", "--", "swiftc", "-module-name", module]
            }

            static func link(in package: Swift.String) -> [Swift.String] {
                ["ld", "-o", package + "/.build/out/Products/Debug/tool"]
            }

            static func store(_ module: Swift.String, in package: Swift.String) throws -> [UInt8] {
                let elements: [MessagePack.Value] = link(in: package).map { argument in
                    .array([.integer(0), .binary(argument.utf8.map { Byte(bitPattern: $0) })])
                }
                let values: [MessagePack.Value] = [
                    .array(compile(module).map { .string($0) }),
                    .array([.string("Ld"), .string("/tool")]),
                    .array(elements),
                ]
                return try values.flatMap { value in try value.bytes }.map(\.bitPattern)
            }

            static func write(_ store: [UInt8], named name: Swift.String, in package: Swift.String, seconds: Swift.Int) {
                let folder = package + data + "/" + name
                #expect(Fixture.directory(at: folder))
                #expect(Fixture.write(store, to: folder + "/task-store.msgpack"))
                #expect(Fixture.date(folder + "/task-store.msgpack", seconds: seconds))
            }

            @Test
            func `without a record of what was used, the store written last gives the plan`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                Self.write(try Self.store("Old", in: fixture.package), named: "a.xcbuilddata", in: fixture.package, seconds: 1_000)
                Self.write(try Self.store("New", in: fixture.package), named: "b.xcbuilddata", in: fixture.package, seconds: 2_000)
                Self.write(try Self.store("Older", in: fixture.package), named: "c.xcbuilddata", in: fixture.package, seconds: 500)

                let plan = Package.Build.Plan(product: "tool", at: try File.Directory(validating: fixture.package))

                #expect(plan.map { Swift.Array($0.compiles.keys) } == ["New"])
            }

            @Test
            func `a folder that is no store, or whose store does not read, is passed over`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let store = try Self.store("Value", in: fixture.package)
                Self.write(store, named: "a.xcbuilddata", in: fixture.package, seconds: 1_000)
                Self.write(try Self.store("Other", in: fixture.package), named: "b.other", in: fixture.package, seconds: 2_000)
                Self.write(store.dropLast(), named: "c.xcbuilddata", in: fixture.package, seconds: 2_000)
                Self.write([], named: "d.xcbuilddata", in: fixture.package, seconds: 2_000)
                #expect(Fixture.directory(at: fixture.package + Self.data + "/e.xcbuilddata"))

                let plan = Package.Build.Plan(product: "tool", at: try File.Directory(validating: fixture.package))

                #expect(plan.map { Swift.Array($0.compiles.keys) } == ["Value"])
            }

            @Test
            func `a package that was not built has no plan`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let directory = try File.Directory(validating: fixture.package)

                #expect(Package.Build.Plan(product: "tool", at: directory) == nil)
                #expect(Package.Build.Plan(product: "tool", at: directory, scratch: "") == nil)
            }

            @Test
            func `a replay signs what it linked`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let product = "/Products/Debug/tool"
                try Fixture.link(at: fixture.root + "/codesign", running: "echo \"$@\" > \"\(fixture.root)/signed\"\n")
                let plan = Package.Build.Plan(
                    commands: [["/bin/sh", "-c", "exit 0", "sh", "-o", product], [fixture.root + "/codesign", "--force", product]],
                    directory: try File.Directory(validating: fixture.root)
                )

                _ = try plan.replay(changed: [], product: "tool")

                #expect(Fixture.output(of: "/bin/cat", [fixture.root + "/signed"]) == "--force \(product)\n")
            }

            @Test
            func `a replay compiles its modules in the order of their names`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let interface = fixture.root + "/interface"
                #expect(Fixture.write("same", to: interface))
                let names = ["C", "A", "D", "B"]
                var commands = [["/bin/sh", "-c", "exit 0", "sh", "-o", "/Products/Debug/tool"]]
                for name in names {
                    let list = fixture.root + "/" + name + ".SwiftFileList"
                    #expect(Fixture.write("/" + name + ".swift\n", to: list))
                    commands.append([
                        "builtin-SwiftDriver", "--", "/bin/sh", "-c", "echo \(name) >> \"\(fixture.root)/ran\"", "sh",
                        "-module-name", name, "@" + list, "-emit-module-path", interface,
                    ])
                }
                let plan = Package.Build.Plan(commands: commands, directory: try File.Directory(validating: fixture.root))

                _ = try plan.replay(changed: names.map { "/" + $0 + ".swift" }, product: "tool")

                #expect(Fixture.output(of: "/bin/cat", [fixture.root + "/ran"]) == "A\nB\nC\nD\n")
            }

            static func plan(in root: Swift.String, compile: Swift.String, interface: Swift.String?) throws -> Package.Build.Plan {
                #expect(Fixture.write("/listed.swift\n", to: root + "/Value.SwiftFileList"))
                return Package.Build.Plan(
                    commands: [
                        ["builtin-SwiftDriver", "--", "/bin/sh", "-c", compile, "sh", "-module-name", "Value", "@" + root + "/Value.SwiftFileList"]
                            + (interface.map { ["-emit-module-path", $0] } ?? []),
                        ["builtin-SwiftDriver", "--", "swiftc", "-module-name", "Unlisted"],
                        ["/bin/sh", "-c", "exit 0", "sh", "-o", "/Products/Debug/tool"],
                    ],
                    directory: try File.Directory(validating: root)
                )
            }

            @Test
            func `a compile that fails names its module, and one past its time is told as such`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }

                let failing = try Self.plan(in: fixture.root, compile: "echo out; echo err >&2; exit 2", interface: nil)
                #expect(
                    throws: Package.Build.Error.compile(
                        module: "Value",
                        termination: .exited(code: 2),
                        stdout: Array("out\n".utf8),
                        stderr: Array("err\n".utf8)
                    )
                ) {
                    _ = try failing.replay(changed: ["/listed.swift"], product: "tool")
                }

                let hanging = try Self.plan(in: fixture.root, compile: "exec sleep 30", interface: nil)
                let arguments = hanging.compiles["Value"]?.arguments ?? []
                #expect(throws: Package.Build.Error.timedOut(arguments: arguments)) {
                    _ = try hanging.replay(changed: ["/listed.swift"], product: "tool", timeout: .milliseconds(50))
                }
            }

            @Test
            func `a compile that changes its interface, or has none, refuses`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let interface = fixture.root + "/Value.swiftmodule"
                let refused = Package.Build.Replay.refused(.interface(module: "Value"))

                let silent = try Self.plan(in: fixture.root, compile: "exit 0", interface: nil)
                #expect(try silent.replay(changed: ["/listed.swift"], product: "tool") == refused)

                #expect(Fixture.write("before", to: interface))
                let changing = try Self.plan(in: fixture.root, compile: "echo after > \"\(interface)\"", interface: interface)
                #expect(try changing.replay(changed: ["/listed.swift"], product: "tool") == refused)

                let same = try Self.plan(in: fixture.root, compile: "exit 0", interface: interface)
                guard case .rebuilt(let modules, let product, _) = try same.replay(changed: ["/listed.swift"], product: "tool") else {
                    Issue.record("Expected a rebuild")
                    return
                }
                #expect(modules == ["Value"])
                #expect(product == "/Products/Debug/tool")
            }
        }
    }
#endif
