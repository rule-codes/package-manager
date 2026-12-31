#if SwiftSyntax
    import Git
    import Package_Manager_Syntax
    import SwiftParser
    import SwiftSyntax
    import Testing

    @Suite struct `Package.Manifest.Call Tests` {
        static func call(_ text: Swift::String) throws -> Package.Manifest.Call {
            try #require(Package.Manifest.Call.all(in: Parser.parse(source: text)).first)
        }

        static func version(_ text: Swift::String) throws -> Version.Semantic {
            try #require(Version.Semantic(parsing: text))
        }

        @Test func `the calls of a manifest are found from the outside in`() {
            let calls = Package.Manifest.Call.all(in: Parser.parse(source: "let package = Package(targets: [.target(name: \"A\"), Target.testTarget(name: \"B\")])"))
            #expect(calls.map(\.isPackage) == [true, false, false])
            #expect(calls.map(\.factory) == [nil, "target", "testTarget"])
            #expect(calls.map(\.implicitFactory) == [nil, "target", nil])
        }

        @Test func `an argument is read by its label, as an expression, a text or a list`() throws {
            let call = try Self.call(".target(name: \"A\", path: \"a\\u{62}\", dependencies: [\"B\", c], exclude: all, sources: [])")
            #expect(call.text("name") == "A")
            #expect(call.text("path") == "ab")
            #expect(call.text("exclude") == nil)
            #expect(call.argument("exclude")?.trimmedDescription == "all")
            #expect(call.argument("absent") == nil)
            #expect(call.elements("dependencies")?.map(\.trimmedDescription) == ["\"B\"", "c"])
            #expect(call.elements("sources")?.isEmpty == true)
            #expect(call.elements("exclude") == nil)
        }

        @Test func `only a call is a call, and only a plain literal is a text`() throws {
            let call = try Self.call("f(g(), \"A\", \"\\(b)\")")
            let arguments = call.syntax.arguments.map(\.expression)
            #expect(arguments.map { Package.Manifest.Call($0) != nil } == [true, false, false])
            #expect(arguments.map { Package.Manifest.Call.text($0) } == [nil, "A", nil])
        }

        @Test(
            arguments: [
                ("name: \"n\", url: \"https://a.b/C.git\"", .url("https://a.b/C.git"), "c"), ("path: \"../C\"", .path("../C"), "c"),
                ("id: \"a.C\"", .registry("a.C"), "c"), ("url: address", nil, nil), ("name: \"n\"", nil, nil),
            ] as [(Swift::String, Package.Manifest.Declaration.Dependency.Address?, Swift::String?)]
        )
        func `an address says of which kind it is, and gives the identity`(
            arguments: Swift::String,
            address: Package.Manifest.Declaration.Dependency.Address?,
            identity: Swift::String?
        ) throws {
            let read = try Self.call(".package(\(arguments))").address
            #expect(read == address)
            #expect(read?.identity == identity)
        }

        @Test func `a label that names no address gives none`() {
            #expect(Package.Manifest.Declaration.Dependency.Address("branch", "main") == nil)
        }

        @Test func `each way to state a requirement is read`() throws {
            let one = try Self.version("1.2.3")
            let two = try Self.version("2.0.0")
            let branch = try #require(Git.Branch(rawValue: "main"))
            let hash = Swift::String(repeating: "a", count: 40)
            let commit = try #require(Git.Object.ID(rawValue: hash))
            let cases: [(written: Swift::String, requirement: Package.Requirement)] = [
                ("from: \"1.2.3\"", .from(one)), (".upToNextMajor(from: \"1.2.3\")", .from(one)),
                (".upToNextMinor(from: \"1.2.3\")", .upToNextMinor(from: one)),
                ("exact: \"1.2.3\"", .exact(one)), (".exact(\"1.2.3\")", .exact(one)),
                ("branch: \"main\"", .branch(branch)), ("revision: \"\(hash)\"", .revision(commit)),
                ("\"1.2.3\"..<\"2.0.0\"", .range(.init(lower: .inclusive(one), upper: .exclusive(two)))),
                ("\"1.2.3\"...\"2.0.0\"", .range(.init(lower: .inclusive(one), upper: .inclusive(two)))),
            ]
            for (written, requirement) in cases {
                #expect(try Self.call(".package(name: \"a\", url: \"u\", \(written), traits: [])").requirement?.value == requirement, "\(written)")
            }
        }

        @Test(arguments: [
            "url: \"u\"", "path: \"p\", from: \"1.2.3\"", "url: \"u\", from: version", "url: \"u\", from: \"one\"", "url: \"u\", since: \"1.2.3\"",
            "url: \"u\", \"1.2.3\" + \"2.0.0\"", "url: \"u\", \"1.2.3\"..<next", "url: \"u\", any", "url: \"u\", .exact()",
        ])
        func `what states no readable requirement gives none`(arguments: Swift::String) throws {
            #expect(try Self.call(".package(\(arguments))").requirement?.value == nil)
        }

        @Test func `the argument of a requirement is found where it cannot be read, and a path has none`() throws {
            #expect(try Self.call(".package(url: \"u\", from: version)").requirement?.argument.trimmedDescription == "from: version")
            #expect(try Self.call(".package(path: \"p\")").requirement == nil)
            #expect(try Self.call(".package(id: \"a.b\", traits: [])").requirement == nil)
        }
    }
#endif
