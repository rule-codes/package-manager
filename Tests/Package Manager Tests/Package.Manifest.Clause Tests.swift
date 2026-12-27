import Git
import Package_Manager
import Package_Manager_Model
import Path
import Testing

enum `Package.Manifest.Clause Tests` {}

extension `Package.Manifest.Clause Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Package.Manifest.Clause Tests`.Test.Unit {
    private static let manifest = """
        // swift-tools-version: 6.4
        import PackageDescription

        let package = Package(
            name: "consumer",
            dependencies: [
                .package(url: "https://github.com/foo/swift-alpha.git", branch: "main"),
                .package(url: "https://github.com/foo/swift-beta.git", .upToNextMajor(from: "1.0.0")),
                .package(path: "../swift-gamma")
            ],
            targets: []
        )
        """

    @Test
    func `all finds every package clause in source order`() {
        let clauses = Package.Manifest.Clause.all(in: Self.manifest)
        #expect(clauses.count == 3)
        #expect(clauses[0].declared.url?.text == "https://github.com/foo/swift-alpha.git")
        #expect(clauses[1].declared.url?.text == "https://github.com/foo/swift-beta.git")
        #expect(clauses[2].declared.path?.portable == "../swift-gamma")
    }

    @Test
    func `nested parentheses in a requirement do not close the clause early`() {
        let clauses = Package.Manifest.Clause.all(in: Self.manifest)
        #expect(clauses[1].text.hasSuffix("(from: \"1.0.0\"))"))
        #expect(clauses[1].declared.url?.text == "https://github.com/foo/swift-beta.git")
    }

    @Test
    func `whitespace between package and its arguments is accepted`() {
        let source =
            #"dependencies: [.package (url: "https://example.com/swift-alpha.git", branch: "main")]"#
        #expect(
            Package.Manifest.Clause.all(in: source).first?.declared.url?.text
                == "https://example.com/swift-alpha.git"
        )
    }

    @Test
    func `source control facts include branch and exclude comments`() {
        let source = """
            // .package(url: "https://github.com/swift-molecules/ignored.git", branch: "feature")
            .package(url: "https://github.com/swift-molecules/swift-alpha.git", branch: "main")
            """
        let facts = Package.Manifest.Dependency.Repository.all(
            in: source,
            document: "Package.swift"
        )
        #expect(
            facts == [
                .init(
                    url: Package.Manifest.Dependency.Location("https://github.com/swift-molecules/swift-alpha.git")!,
                    branch: "main",
                    document: "Package.swift"
                )
            ]
        )
    }

    @Test
    func `url locates the clause by derived identity`() {
        let clause = Package.Manifest.Clause.url(identity: "swift-beta", in: Self.manifest)
        #expect(clause?.declared.url?.text == "https://github.com/foo/swift-beta.git")
    }

    @Test
    func `url returns nil when no dependency has that identity`() {
        #expect(Package.Manifest.Clause.url(identity: "swift-delta", in: Self.manifest) == nil)
    }

    @Test(arguments: [
        ("https://github.com/foo/swift-alpha.git", "swift-alpha"),
        ("https://github.com/foo/swift-alpha", "swift-alpha"),
        ("https://github.com/foo/swift-alpha.git/", "swift-alpha"),
        ("https://github.com/Foo/Swift-Alpha.git", "swift-alpha"),
    ])
    func `identity derivation strips git, slash, and case`(
        url: Swift.String,
        expected: Swift.String
    ) throws {
        let location = try #require(Package.Manifest.Dependency.Location(url))
        #expect(Package.Manifest.Clause.identity(ofURL: location) == expected)
    }

    @Test
    func `compose then restore is byte-identical`() {
        let original = Self.manifest
        let clause = Package.Manifest.Clause.url(identity: "swift-alpha", in: original)!
        let planned = ".package(path: \"/abs/Packages/swift-alpha\")"

        let composed = clause.replacing(with: planned)
        #expect(composed.contains(planned))
        #expect(!composed.contains("https://github.com/foo/swift-alpha.git"))

        let composedClause = Package.Manifest.Clause.all(in: composed).first { $0.text == planned }!
        let restored = composedClause.replacing(with: clause.text)
        #expect(restored == original)
    }
}

extension `Package.Manifest.Clause Tests`.Test.`Edge Case` {
    @Test
    func `a parenthesis inside a quoted path does not truncate the clause`() {
        let source = "deps: [.package(path: \"/tmp/a(b)/swift-x\")]"
        let clause = Package.Manifest.Clause.all(in: source).first
        #expect(clause?.declared.path?.portable == "/tmp/a(b)/swift-x")
        #expect(clause?.text == ".package(path: \"/tmp/a(b)/swift-x\")")
    }

    @Test
    func `unbalanced parentheses stop enumeration without trapping`() {
        let source = ".package(url: \"https://example.com/x.git\""
        #expect(Package.Manifest.Clause.all(in: source).isEmpty)
    }

    @Test
    func `a member that only begins like a package clause is passed over`() {
        let source = "[.packages, .package, .package\t\r\n (path: \"/x\"), .package"
        #expect(Package.Manifest.Clause.all(in: source).map(\.text) == [".package\t\r\n (path: \"/x\")"])
        #expect(Package.Manifest.Clause.all(in: ".package").isEmpty)
    }

    @Test
    func `an escaped quote does not close a string`() {
        let source = #".package(name: "a\")", path: "/x"), .package(path: "/y")"#
        #expect(Package.Manifest.Clause.all(in: source).map(\.text) == [#".package(name: "a\")", path: "/x")"#, #".package(path: "/y")"#])
    }

    @Test(arguments: [#"url:"#, #"url: "https://example.com"#, "url: name", #"url: " ""#])
    func `a label without a whole string declares nothing`(text: Swift.String) {
        #expect(Package.Manifest.Clause.Declared(text).url == nil)
    }

    @Test
    func `a path that is none is not declared`() {
        #expect(Package.Manifest.Clause.Declared(#"path: """#).path == nil)
        #expect(Package.Manifest.Clause.Declared(#"path: "/x""#).path?.portable == "/x")
    }

    @Test
    func `a clause is replaced in the source it was read from, text outside ASCII included`() {
        let source = #"// é 👩‍👩‍👧 .package(path: "/ü") ß"#
        let clause = Package.Manifest.Clause.all(in: source).first
        #expect(clause?.text == #".package(path: "/ü")"#)
        #expect(clause.map { Array(source.utf8)[$0.range] } == clause.map { Array($0.text.utf8)[...] })
        #expect(clause?.replacing(with: "é") == "// é 👩‍👩‍👧 é ß")
    }

    @Test
    func `a url clause reports no declared path and a path clause no declared url`() {
        let url = Package.Manifest.Clause.all(
            in: ".package(url: \"https://e.com/x.git\", branch: \"main\")"
        ).first
        #expect(url?.declared.path == nil)
        let path = Package.Manifest.Clause.all(in: ".package(path: \"/x\")").first
        #expect(path?.declared.url == nil)
    }
}

extension `Package.Manager Tests` {

    @Suite
    struct `Identity Test` {

        @Test(arguments: [
            ("https://example.com/Alpha.git/", "alpha"),
            ("Beta", "beta"),
            ("/", ""),
            (".git", ""),
            ("a/.git", "a"),
            ("a//", "a"),
        ])
        func `the identity of a location is its last part, without git`(location: Swift.String, identity: Swift.String) throws {
            let location = try #require(Package.Manifest.Dependency.Location(location))
            #expect(Package.Manifest.Clause.identity(ofURL: location) == identity)
        }

        @Test
        func `a pin whose kind is not known names its package`() {
            #expect(throws: Package.Resolved.Error.pin(identity: "alpha")) {
                _ = try Package.Resolved(
                    parsing: #"{"version":3,"pins":[{"identity":"alpha","location":"x","kind":"unknown","state":{}}]}"#
                )
            }
        }
    }
}
