#if !os(Windows)
    import File_System
    import Package_Manager_Model
    import Testing

    @testable import Package_Manager

    extension `Package.Manager Tests` {

        @Suite
        struct `Refusal Test` {

            static func dump(_ dependency: Swift.String) -> Swift.String {
                #"{"name":"fixture","toolsVersion":{"_version":"6.4.0"},"dependencies":[\#(dependency)]}"#
            }

            static func remote(_ url: Swift.String, _ requirement: Swift.String) -> Swift.String {
                dump(
                    #"{"sourceControl":[{"identity":"alpha","location":{"remote":[{"urlString":"\#(url)"}]},"requirement":\#(requirement)}]}"#
                )
            }

            static func printing(_ text: Swift.String, in root: Swift.String) throws -> Package.Manager {
                #expect(Fixture.write(text, to: root + "/printed"))
                return try `Command Test`.manager(in: root, "cat \"\(root)/printed\"")
            }

            @Test(arguments: [
                "not JSON",
                "[]",
                "{}",
                #"{"name":"fixture"}"#,
                #"{"name":"fixture","toolsVersion":{"_version":"six"},"dependencies":[]}"#,
                #"{"name":"fixture","toolsVersion":{"_version":"6.4.0 and more"},"dependencies":[]}"#,
                #"{"name":"fixture","toolsVersion":{"_version":"6.4.0"}}"#,
                dump("1"),
                dump("{}"),
                dump(#"{"fileSystem":[{"identity":"alpha"}]}"#),
                dump(#"{"fileSystem":[{"identity":"alpha","path":""}]}"#),
                dump(#"{"registry":[{"identity":"alpha","requirement":{"exact":["1.0.0"]}}]}"#),
                remote("https://[", #"{"branch":["main"]}"#),
                remote("https://example.com/alpha", "1"),
                remote("https://example.com/alpha", "{}"),
                remote("https://example.com/alpha", #"{"exact":["one"]}"#),
                remote("https://example.com/alpha", #"{"exact":["1.0.0 and more"]}"#),
                remote("https://example.com/alpha", #"{"range":[{"lowerBound":"1.0.0"}]}"#),
                remote("https://example.com/alpha", #"{"branch":["two words"]}"#),
                remote("https://example.com/alpha", #"{"revision":["main"]}"#),
            ])
            func `a dumped manifest that is not SwiftPM's is refused`(dumped: Swift.String) throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing(dumped, in: fixture.root)

                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.manifest(at: try File.Directory(validating: fixture.package))
                }
            }

            @Test
            func `a command that prints nothing gave no output`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing("", in: fixture.root)

                #expect(throws: Package.Manager.Error.output) {
                    _ = try manager.evaluation(at: try File.Directory(validating: fixture.package))
                }
            }

            @Test
            func `a dumped range keeps its bounds`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let requirement = #"{"range":[{"lowerBound":"1.2.3","upperBound":"2.0.0"}]}"#
                let manager = try Self.printing(Self.remote("https://example.com/alpha", requirement), in: fixture.root)

                let manifest = try manager.manifest(at: try File.Directory(validating: fixture.package))

                guard case .url(_, let range) = manifest.dependencies.first?.source else {
                    Issue.record("Unexpected sources \(manifest.dependencies)")
                    return
                }
                #expect(range == Version.Semantic(major: 1, minor: 2, patch: 3)..<Version.Semantic(major: 2, minor: 0, patch: 0))
            }

            @Test
            func `an evaluation of what is not a manifest is refused, with a cache and without`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing("{}", in: fixture.root)
                let directory = try File.Directory(validating: fixture.package)
                let cache = try File.Directory(validating: fixture.root + "/cache")

                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.evaluation(at: directory)
                }
                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.evaluation(at: directory, cache: nil)
                }
                #expect(throws: Package.Manager.Error.manifest) {
                    _ = try manager.evaluation(at: directory, cache: cache)
                }
                #expect(!Fixture.exists(fixture.root + "/cache"))
            }

            @Test(arguments: ["not JSON", "{}"])
            func `a cached evaluation that does not read is made again`(text: Swift.String) throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing(Self.dump(""), in: fixture.root)
                let directory = try File.Directory(validating: fixture.package)
                let cache = try File.Directory(validating: fixture.root + "/cache")

                let first = try manager.evaluation(at: directory, cache: cache)
                let stored = try #require(Fixture.files(in: fixture.root + "/cache").first)
                #expect(Fixture.write(text, to: stored))

                #expect(try manager.evaluation(at: directory, cache: cache) == first)
                #expect(Fixture.output(of: "/bin/cat", [stored]) != text)
            }

            @Test
            func `an evaluation does not need its cache to be writable`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing(Self.dump(""), in: fixture.root)
                let cache = try File.Directory(validating: fixture.package + "/Package.swift/cache")

                let evaluation = try manager.evaluation(at: try File.Directory(validating: fixture.package), cache: cache)

                #expect(evaluation.name == "fixture")
            }

            @Test
            func `a directory without a manifest has none to read`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                for path in [fixture.root + "/absent", fixture.root] {
                    let directory = try File.Directory(validating: path)
                    #expect(throws: Package.Manager.Error.manifestUnavailable(directory: path)) {
                        _ = try Package.Manager().manifestSource(at: directory)
                    }
                }
            }

            private static func isUnstarted(_ body: () throws(Package.Manager.Error) -> Void) -> Bool {
                do throws(Package.Manager.Error) { try body() } catch { if case .execution = error { return true } }
                return false
            }

            @Test
            func `an executable that is absent did not run`() throws {
                let manager = Package.Manager(executable: "/absent/swift")
                let directory = try File.Directory(validating: "/")

                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in try manager.build(product: "tool", at: directory) })
                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in try manager.unedit("alpha", at: directory) })
                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in _ = try manager.manifest(at: directory) })
                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in _ = try manager.toolchain(timeout: .seconds(30)) })
            }

            @Test
            func `an argument that holds a NUL is refused, not run`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let directory = try File.Directory(validating: fixture.package)
                let step = Package.Build.Step(directory: directory, arguments: ["/bin/echo", "a\0b"])

                #expect(throws: Package.Build.Error.execution(arguments: step.arguments)) { try step.run() }
                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in try Package.Manager().unedit("a\0b", at: directory) })
                #expect(Self.isUnstarted { () throws(Package.Manager.Error) in try Package.Manager(executable: "/bin/echo\0").unedit("a", at: directory) })
            }

            @Test
            func `a command past its time is told with its directory`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try `Command Test`.manager(in: fixture.root, "exec sleep 30")
                let directory = try File.Directory(validating: fixture.package)
                let bound = Swift.Duration.milliseconds(50)

                #expect(throws: Package.Manager.Error.timedOut(directory: fixture.package)) {
                    try manager.build(product: "tool", at: directory, timeout: bound)
                }
                #expect(throws: Package.Manager.Error.timedOut(directory: fixture.package)) {
                    try manager.unedit("alpha", at: directory, timeout: bound)
                }
                #expect(throws: Package.Manager.Error.timedOut(directory: manager.executable)) {
                    _ = try manager.toolchain(timeout: bound)
                }
            }

            @Test
            func `a toolchain that prints no version is refused`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let silent = try Self.printing("", in: fixture.root)

                #expect(throws: Package.Manager.Error.toolchain) {
                    _ = try silent.toolchain(timeout: .seconds(30))
                }
            }

            @Test
            func `a toolchain is what it prints`() throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                let manager = try Self.printing("Swift 6.4\n", in: fixture.root)

                #expect(try manager.toolchain(timeout: .seconds(30)).map(\.bitPattern) == Array("Swift 6.4\n".utf8))
            }

            @Test(arguments: ["not JSON", #"{"version":6,"object":{"dependencies":[]}}"#])
            func `a workspace state this package does not know is refused`(state: Swift.String) throws {
                let fixture = try Fixture.make()
                defer { Fixture.remove(fixture.root) }
                #expect(Fixture.write(state, to: fixture.root + "/workspace-state.json"))
                let directory = try File.Directory(validating: fixture.package)

                #expect(throws: Package.Manager.Error.state) {
                    _ = try Package.Manager().resolution(at: directory, scratch: fixture.root)
                }
            }
        }
    }
#endif
