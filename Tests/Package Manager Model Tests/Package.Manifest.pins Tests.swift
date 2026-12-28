import Package_Manager_Model
import Testing

@Suite struct `Package.Manifest.pins Tests` {
    private static func manifest(_ dependencies: Swift::String) -> [Byte] {
        [Byte](utf8: "let package = Package(name: \"x\", dependencies: [\n\(dependencies)\n])\n")
    }

    private static func adds(
        from before: Swift::String,
        to after: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) -> Swift::Bool {
        try Package.Manifest.pins(from: manifest(before), to: manifest(after))
    }

    private static let branch = #".package(url: "https://github.com/a/alpha", branch: "main"),"#
    private static let revision = #".package(url: "https://github.com/a/alpha", revision: "abc"),"#

    @Test(arguments: [
        #".package(url: "https://github.com/a/alpha", revision: "abc"),"#,
        #".package(url: "https://github.com/a/alpha", exact: "1.2.3"),"#,
        #".package(url: "https://github.com/a/alpha", .exact("1.2.3")),"#,
        #".package(url: "https://github.com/a/alpha", .revision("abc")),"#,
        #".package(id: "a.alpha", exact: Version(1, 2, 3)),"#,
        #".package(url: "https://github.com/a/alpha", Requirement.exact("1.2.3")),"#,
        #".package(url: "https://github.com/a/alpha", revision: "abc""#,
        #".package(name: f(.package(url: "u", exact: "1.0.0"))),"#,
    ])
    func `an edit that adds a revision or exact requirement pins`(
        _ after: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.adds(from: Self.branch, to: after))
    }

    @Test func `changing a revision or an exact version pins`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        #expect(try Self.adds(from: Self.revision, to: #".package(url: "https://github.com/a/alpha", revision: "def"),"#))
        #expect(
            try Self.adds(
                from: #".package(url: "u", exact: Version(1, 2, 3)),"#,
                to: #".package(url: "u", exact: Version(1, 2, 4)),"#
            )
        )
        #expect(try Self.adds(from: Self.revision, to: Self.revision + Self.revision))
    }

    @Test(arguments: [
        "// .package(url: \"u\", exact: \"1.0.0\")",
        "/* exact: \"1.0.0\" */",
        #".package(url: "https://github.com/a/alpha", branch: "main"), // exact: "1.0.0""#,
        #".package(url: "https://github.com/a/alpha", branch: "exact: 1.0.0"),"#,
        #".package(url: "https://github.com/a/alpha", from: "1.0.0"),"#,
        #".package(url: "https://github.com/a/alpha", .upToNextMajor(from: "1.0.0")),"#,
        #".package(url: "https://github.com/a/alpha", .exact),"#,
        #".package(url: "https://github.com/a/alpha", .exact("1.0.0").self),"#,
        #".product(name: "A", exact: "1.0.0"),"#,
        "",
    ])
    func `a comment, a string or another requirement does not pin`(
        _ after: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try !Self.adds(from: Self.branch, to: after))
    }

    @Test func `the same requirement for another package pins`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        #expect(try Self.adds(from: Self.revision, to: #".package(url: "https://github.com/a/beta", revision: "abc"),"#))
        #expect(
            try Self.adds(
                from: #".package(path: "a", .exact("1.0.0")),"#,
                to: #".package(path: "b", .exact("1.0.0")),"#
            )
        )
        #expect(try Self.adds(from: #".package(id: "a.b", exact: "1"),"#, to: #".package(id: "a.b", revision: "1"),"#))
    }

    @Test func `a kept or removed requirement does not pin`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        #expect(try !Self.adds(from: Self.revision, to: "// moved\n" + Self.revision))
        #expect(try !Self.adds(from: Self.revision, to: Self.branch))
        #expect(
            try !Self.adds(
                from: #".package(url: "u", exact: "1.0.0"),"#,
                to: #".package(url: "u", .exact("1.0.0")),"#
            )
        )
    }
}
