#if !os(Windows)
    import Byte
    import File_System
    import Git
    import Package_Manager_Model
    import Package_Registry
    import Process
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Package_Manager

    extension `Package.Manager Tests` {

        @Suite
        struct `Command Test` {

            static func manager(in root: Swift.String, _ body: Swift.String) throws -> Package.Manager {
                let path = root + "/swift"
                try Fixture.link(at: path, running: body + "\n")
                return Package.Manager(executable: path)
            }

            static func arguments(in root: Swift.String) -> Swift.String? {
                Fixture.output(of: "/bin/cat", [root + "/arguments"])
            }

            @Test
            func `edit, unedit and build pass SwiftPM their arguments`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.manager(in: fixture.root, "echo \"$@\" >> \"\(fixture.root)/arguments\"")
                let directory = try File.Directory(validating: fixture.package)

                try manager.edit("alpha", path: File.Path("/work/alpha"), at: directory)
                try manager.unedit("alpha", at: directory)
                try manager.unedit("beta", at: directory, changes: .discarded)
                try manager.build(product: "tool", at: directory)
                try manager.build(product: "tool", at: directory, scratch: "/scratch", configuration: .release)

                #expect(
                    Self.arguments(in: fixture.root) == """
                        package edit alpha --path /work/alpha
                        package unedit alpha
                        package unedit --force beta
                        build -c debug --product tool
                        build -c release --product tool --scratch-path /scratch

                        """
                )
            }

            @Test
            func `an evaluation goes to the runner it is given, with its folder and its limit`() throws {
                let directory = try File.Directory(validating: "/work/alpha")
                let json = #"{"name":"alpha","toolsVersion":{"_version":"6.0.0"},"dependencies":[]}"#

                let evaluation = try Package.Manager().evaluation(at: directory, timeout: .seconds(5)) { configuration throws(Process.Error) in
                    #expect(configuration.executable == Package.Manager.launcher)
                    #expect(configuration.arguments == ["swift", "package", "dump-package"])
                    #expect(configuration.directory == directory.path)
                    #expect(configuration.timeout == .seconds(5))
                    return Process.Output(status: .exited(code: 0), stdout: Array(json.utf8), stderr: [])
                }

                #expect(evaluation.name == "alpha")
                #expect(throws: Package.Manager.Error.execution(.executableNotFound(Package.Manager.launcher))) {
                    try Package.Manager().evaluation(at: directory) { configuration throws(Process.Error) in throw .executableNotFound(configuration.executable) }
                }
            }

            @Test
            func `a command that fails tells its status and what it wrote`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.manager(in: fixture.root, "echo out; echo err >&2; exit 3")
                let directory = try File.Directory(validating: fixture.package)
                let out = Array("out\n".utf8)
                let err = Array("err\n".utf8)

                #expect(throws: Package.Manager.Error.build(termination: .exited(code: 3), stdout: out, stderr: err)) {
                    try manager.build(product: "tool", at: directory)
                }
                #expect(throws: Package.Manager.Error.command(termination: .exited(code: 3), stderr: err)) {
                    try manager.unedit("alpha", at: directory)
                }
                #expect(throws: Package.Manager.Error.command(termination: .exited(code: 3), stderr: err)) {
                    _ = try manager.manifest(at: directory)
                }
                #expect(throws: Package.Manager.Error.command(termination: .exited(code: 3), stderr: err)) {
                    _ = try manager.toolchain(timeout: .seconds(30))
                }
            }

            @Test(.hang)
            func `a stream that was not read has nothing written`() {
                #expect(Process.Output.written(nil) == [])
                #expect(Process.Output.written([1, 2]) == [1, 2])
            }

            @Test
            func `a command that waits for the build lock past its time is told as locked`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.manager(in: fixture.root, "echo 'Another instance is already running using /x' >&2; exec sleep 30")
                let directory = try File.Directory(validating: fixture.package)

                #expect(throws: Package.Manager.Error.locked(directory: directory.path.string)) {
                    try manager.unedit("alpha", at: directory, timeout: .seconds(2))
                }
            }

            @Test
            func `a dumped manifest gives each dependency its source and requirement`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let object = "9bbec44787745de50bc80ed8191d055ba51ed2b5"
                let requirements = [
                    #""exact":["1.2.3"]"#,
                    #""range":[{"lowerBound":"1.0.0","upperBound":"2.0.0"}]"#,
                    #""branch":["main"]"#,
                    #""revision":["\#(object)"]"#,
                ]
                var records = requirements.map { requirement in
                    #"{"sourceControl":[{"identity":"alpha","location":{"remote":[{"urlString":"https://example.com/alpha"}]},"requirement":{\#(requirement)}}]}"#
                }
                records.append(#"{"registry":[{"identity":"scope.name","requirement":{"exact":["1.0.0"]}}]}"#)
                let json = #"{"name":"fixture","toolsVersion":{"_version":"6.4.0"},"dependencies":[\#(records.joined(separator: ","))]}"#
                #expect(Fixture.write(json, to: fixture.root + "/manifest.json"))
                let manager = try Self.manager(in: fixture.root, "cat \"\(fixture.root)/manifest.json\"")

                let manifest = try manager.manifest(at: try File.Directory(validating: fixture.package))

                #expect(manifest.dependencies.count == 5)
                #expect(manifest.dependencies.map(\.source.kind) == [.url, .url, .url, .url, .registry])
                guard case .url(_, let exact) = manifest.dependencies[0].source,
                    case .url(_, let branch) = manifest.dependencies[2].source,
                    case .registry(let identity, _) = manifest.dependencies[4].source
                else {
                    Issue.record("Unexpected sources \(manifest.dependencies)")
                    return
                }
                #expect(exact == .exact(.init(major: 1, minor: 2, patch: 3)))
                #expect(branch == .branch("main"))
                #expect(try identity == Package.Registry.Identifier("scope.name"))
            }

            @Test
            func `a registry dependency whose identifier the protocol refuses is refused`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let record = #"{"registry":[{"identity":"scope.na.me","requirement":{"exact":["1.0.0"]}}]}"#
                let json = #"{"name":"fixture","toolsVersion":{"_version":"6.4.0"},"dependencies":[\#(record)]}"#
                #expect(Fixture.write(json, to: fixture.root + "/manifest.json"))
                let manager = try Self.manager(in: fixture.root, "cat \"\(fixture.root)/manifest.json\"")

                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.manifest(at: try File.Directory(validating: fixture.package))
                }
            }

            @Test
            func `a local repository keeps its path, and a location with neither is refused`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.manager(in: fixture.root, "cat \"\(fixture.root)/manifest.json\"")
                let directory = try File.Directory(validating: fixture.package)
                func dumped(_ location: Swift.String) -> Bool {
                    let record = #"{"identity":"alpha","location":{\#(location)},"requirement":{"branch":["main"]}}"#
                    let json = #"{"name":"fixture","toolsVersion":{"_version":"6.4.0"},"dependencies":[{"sourceControl":[\#(record)]}]}"#
                    return Fixture.write(json, to: fixture.root + "/manifest.json")
                }

                #expect(dumped(#""local":["/work/alpha"]"#))
                guard case .url(let location, _) = try manager.manifest(at: directory).dependencies.first?.source else {
                    Issue.record("Expected a source-control dependency")
                    return
                }
                #expect("\(location)" == "/work/alpha")

                #expect(dumped(""))
                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.manifest(at: directory)
                }
            }

            @Test
            func `resolution reads the workspace state of the scratch directory`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = Package.Manager()
                let directory = try File.Directory(validating: fixture.package)

                #expect(throws: Package.Manager.Error.state) {
                    _ = try manager.resolution(at: directory, scratch: fixture.scratch)
                }
                #expect(Fixture.directory(at: fixture.scratch))
                #expect(
                    Fixture.write(
                        #"{"version":7,"object":{"artifacts":[],"prebuilts":[],"dependencies":[]}}"#,
                        to: fixture.scratch + "/workspace-state.json"
                    )
                )
                #expect(try manager.resolution(at: directory, scratch: fixture.scratch).dependencies.isEmpty)
            }

            @Test
            func `versioned manifests are read in the order of their names`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                #expect(Fixture.write("b", to: fixture.package + "/Package@swift-6.3.swift"))
                #expect(Fixture.write("a", to: fixture.package + "/Package@swift-6.2.swift"))

                let source = try Package.Manager().manifestSource(at: try File.Directory(validating: fixture.package))
                let text = Swift.String(decoding: source.map(\.bitPattern), as: UTF8.self)

                #expect(text.hasSuffix("\0Package@swift-6.2.swift\0a\0Package@swift-6.3.swift\0b"))
            }

            @Test
            func `a step tells why it did not run to the end`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let directory = try File.Directory(validating: fixture.package)
                func step(_ arguments: [Swift.String]) -> Package.Build.Step {
                    .init(directory: directory, arguments: arguments)
                }

                #expect(throws: Package.Build.Error.execution(arguments: [])) {
                    try step([]).run()
                }
                #expect(throws: Package.Build.Error.execution(arguments: ["/absent"])) {
                    try step(["/absent"]).run()
                }
                #expect(throws: Package.Build.Error.timedOut(arguments: ["/bin/sleep", "30"])) {
                    try step(["/bin/sleep", "30"]).run(timeout: .seconds(1))
                }
                let failing = ["/bin/sh", "-c", "echo out; echo err >&2; exit 2"]
                #expect(
                    throws: Package.Build.Error.failed(
                        arguments: failing,
                        termination: .exited(code: 2),
                        stdout: Array("out\n".utf8),
                        stderr: Array("err\n".utf8)
                    )
                ) {
                    try step(failing).run()
                }
            }

            @Test
            func `a replay compiles the module of a changed file, then merges and links it`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let root = fixture.root
                let sources = root + "/Sources"
                let objects = root + "/Value-t.build"
                let products = root + "/Products/Debug"
                #expect(Fixture.directory(at: sources))
                #expect(Fixture.directory(at: objects))
                #expect(Fixture.write("", to: sources + "/One Two.swift"))
                #expect(Fixture.write(sources + "/../Sources/One\\ Two.swift\n", to: objects + "/Value.SwiftFileList"))
                let directory = try File.Directory(validating: fixture.package)
                func shell(_ name: Swift.String) -> [Swift.String] {
                    ["/bin/sh", "-c", "echo \(name) >> \"\(root)/ran\"", "sh"]
                }
                let compile =
                    ["builtin-SwiftDriver", "--"] + shell("compile") + [
                        "-module-name", "Value",
                        "@" + objects + "/Value.SwiftFileList",
                        "-output-file-map", objects + "/map.json",
                        "-emit-module-path", sources + "/One Two.swift",
                    ]
                let plan = Package.Build.Plan(
                    commands: [
                        compile,
                        shell("merge") + ["-filelist", objects + "/Value.LinkFileList", "-o", products + "/Value.o"],
                        shell("second") + ["-filelist", objects + "/Value.LinkFileList", "-o", products + "/Z.o"],
                        shell("link") + ["-o", products + "/tool"],
                        shell("sign").dropLast() + [products + "/tool"],
                    ],
                    directory: directory
                )
                #expect(plan.compiles["Value"]?.directory == directory)

                let replay = try plan.replay(changed: [Package.Build.Plan.resolved(sources + "/One Two.swift") ?? ""], product: "tool")

                guard case .rebuilt(let modules, let product, _) = replay else {
                    Issue.record("Expected a rebuild, got \(replay)")
                    return
                }
                #expect(modules == ["Value"])
                #expect(product == products + "/tool")
                #expect(Self.arguments(named: "ran", in: root) == "compile\nmerge\nlink\n")
            }

            static func arguments(named name: Swift.String, in root: Swift.String) -> Swift.String? {
                Fixture.output(of: "/bin/cat", [root + "/" + name])
            }
        }
    }
#endif
