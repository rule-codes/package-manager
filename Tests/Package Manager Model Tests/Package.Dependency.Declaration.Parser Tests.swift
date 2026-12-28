import IETF_RFC_3986
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests` {
    @Suite struct `Declaration Parser` {}
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Declaration Parser` {
    @Test
    func `Parser preserves URL strings and ignores line and nested block comments`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        let source = #"""
            let package = Package(
                dependencies: [
                    // .package(url: "https://github.com/commented/line.git", branch: "main"),
                    /*
                     .package(url: "https://github.com/commented/block.git", branch: "main")
                     /* .package(url: "https://github.com/commented/nested.git", branch: "main") */
                     */
                    .package(url: "https://github.com/swift-compositions/swift-json.git", branch: "main"),
                ]
            )
            """#

        let declarations = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))

        #expect(
            declarations == [
                .url(
                    "https://github.com/swift-compositions/swift-json.git",
                    line: 8
                )
            ]
        )
    }

    @Test
    func `Parser covers every target kind and hoisted product declarations`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        let source = #"""
            let hoisted: Package.Manifest.Target.Dependency = .product(name: "Support", package: "support")
            let package = Package(
                dependencies: [
                    .package(url: "https://github.com/vendor/support.git", branch: "main"),
                ],
                targets: [
                    .target(name: "Library", dependencies: [hoisted]),
                    .testTarget(name: "Tests", dependencies: [hoisted]),
                    .executableTarget(name: "Tool", dependencies: [hoisted]),
                    .macro(name: "Macro", dependencies: [hoisted]),
                    .plugin(name: "Plugin", capability: .buildTool(), dependencies: [hoisted]),
                ]
            )
            """#

        let declarations = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))

        #expect(
            declarations == [
                .url("https://github.com/vendor/support.git", line: 4)
            ]
        )
    }

    @Test
    func `Parser reports path registry dynamic and noncanonical declarations explicitly`()
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        let source = #"""
            .package(path: ".."),
            .package(id: "example.library", from: Version.Semantic(major: 1, minor: 0, patch: 0)),
            .package(url: endpoint, branch: "main"),
            .package(url: "https://github.com/vendor/no-suffix", branch: "main"),
            """#

        let declarations = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))

        #expect(declarations[0] == .path("..", line: 1))
        #expect(declarations[1] == .registry("example.library", line: 2))
        #expect(
            declarations[2]
                == .malformed("package url is not a static string literal", line: 3)
        )
        #expect(
            declarations[3]
                == .url("https://github.com/vendor/no-suffix", line: 4)
        )
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Declaration Parser` {
    private static func parse(
        _ source: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) -> [Package.Dependency.Declaration] {
        try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))
    }

    private static func location(
        _ literal: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) -> [Package.Dependency.Declaration] {
        try parse(".package(url: \(literal))")
    }

    @Test
    func `bytes that are not UTF-8 are refused`() {
        #expect(throws: Package.Dependency.Declaration.Parser.Error.invalidUTF8) {
            _ = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: ".package(") + [Byte(0xFF)])
        }
    }

    @Test(arguments: [
        ("url: base + \"a\"", "package url is not a static string literal"),
        ("url: \"\\(base)/a\"", "package url is not a static string literal"),
        ("url:", "package url is not a static string literal"),
        ("url: \"a\" + suffix", "package url is not a single string literal"),
        ("path: \"a\" + suffix", "package path is not a single string literal"),
        ("id: \"a\" + suffix", "package id is not a single string literal"),
        ("name: \"a\"", "package declaration has no url, path, or id argument"),
        ("choose(url: \"a\")", "package declaration has no url, path, or id argument"),
        ("name ? url: other", "package declaration has no url, path, or id argument"),
        ("", "package declaration has no url, path, or id argument"),
    ])
    func `an argument that states no location is malformed`(
        _ argument: Swift::String,
        _ message: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse("\n.package(\(argument))") == [.malformed(message, line: 2)])
    }

    @Test
    func `a url goes before a path, and a path before an id`() throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse(#".package(id: "a.b", path: "p", url: "u")"#) == [.url("u", line: 1)])
        #expect(try Self.parse(#".package(id: "a.b", path: "p")"#) == [.path("p", line: 1)])
        #expect(try Self.parse(#".package(path: "p", path: "q")"#) == [.path("q", line: 1)])
    }

    @Test(arguments: [
        #".package(name: f([1, 2], { g(3) }), url: "u")"#,
        #".package(url: "u", traits: [.defaults, .trait(name: "url: x")])"#,
        #"package.package(url: "u")"#,
        #"a.b(1).package.package(url: "u",)"#,
    ])
    func `brackets inside an argument and other calls leave the location alone`(
        _ source: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse(source) == [.url("u", line: 1)])
    }

    @Test(arguments: ["package(url: \"u\")", ".package[url: \"u\"]", ".packages(url: \"u\")", ".package", ".", "x.7package(url: \"u\")", "= / 2"])
    func `other text declares nothing`(_ source: Swift::String) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse(source).isEmpty)
    }

    @Test(arguments: [
        ##""a\0\n\r\t\"\\b""##: "a\0\n\r\t\"\\b",
        ##""a\qb""##: "a\\qb",
        ##"#"a\nb"#"##: "a\\nb",
        ##"#"a"b"#"##: "a\"b",
        ###"##"a"#b"##"###: "a\"#b",
        "\"\"\"\na \"quoted\" \"\"b\n\"\"\"": "\na \"quoted\" \"\"b\n",
        "#\"\"\"\na\"\"\"b\n\"\"\"#": "\na\"\"\"b\n",
        "\"é\"": "é",
        "\"// /* .package(\"": "// /* .package(",
    ])
    func `a string literal gives its text`(
        _ literal: Swift::String,
        _ text: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.location(literal) == [.url(text, line: 1)])
    }

    @Test(arguments: [#""\(x)""#, ##"#"\#(x)"#"##, "\"\"\"\n\\(x)\n\"\"\""])
    func `a string that interpolates is not static`(
        _ literal: Swift::String
    ) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.location(literal) == [.malformed("package url is not a static string literal", line: 1)])
    }

    @Test
    func `a raw string interpolates only with its hashes`() throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.location(##"#"\(x)"#"##) == [.url("\\(x)", line: 1)])
        #expect(try Self.location(###"##"\#(x)"##"###) == [.url("\\#(x)", line: 1)])
    }

    @Test(arguments: ["\"a", "\"a\n\"", "\"a\\\n\"", "\"a\\", "#\"a\"", "\"\"\"\na\"\"", "##\"a\"# "])
    func `a string without an end is refused where it opens`(_ literal: Swift::String) {
        #expect(throws: Package.Dependency.Declaration.Parser.Error.unterminatedString(line: 2)) {
            _ = try Self.parse("\n" + literal)
        }
    }

    @Test(arguments: ["/* a", "/* /* */", "/*/", "/* a\n* /"])
    func `a block comment without an end is refused where it opens`(_ comment: Swift::String) {
        #expect(throws: Package.Dependency.Declaration.Parser.Error.unterminatedBlockComment(line: 2)) {
            _ = try Self.parse("\n" + comment)
        }
    }

    @Test(arguments: ["/* a\n /* b\n */ */ ", "// a\n// b\n", "\"\"\"\na\n\"\"\"", "\"\"\"\na\\\n\"\"\"", "\r\n\t\n"])
    func `lines are counted in comments and strings`(_ prefix: Swift::String) throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse(prefix + #".package(url: "u")"#) == [.url("u", line: 3)])
    }

    @Test
    func `numbers, hashes and other signs are read past`() throws(Package.Dependency.Declaration.Parser.Error) {
        #expect(try Self.parse(##"#if 5x_1 #""# @é - .package(url: "u")"##) == [.url("u", line: 1)])
    }
}
