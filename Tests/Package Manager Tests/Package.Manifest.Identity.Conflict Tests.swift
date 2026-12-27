import Package_Manager
import Package_Manager_Model
import Testing

enum `Package.Manifest.Identity.Conflict Tests` {}

extension `Package.Manifest.Identity.Conflict Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Package.Manifest.Identity.Conflict Tests`.Test.Unit {
    @Test
    func `two manifest locations for one identity are fatal`() {
        let entries = [
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("https://github.com/swift-standards/swift-rfc-7578.git")!,
                document: "Package.swift",
                source: .manifest
            ),
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("https://github.com/swift-ietf/swift-rfc-7578.git")!,
                document: "Package@swift-6.3.swift",
                source: .manifest
            ),
        ]

        let finding = Package.Manifest.Identity.Conflict.findings(in: entries).first
        #expect(finding?.identity == "swift-rfc-7578")
        #expect(finding?.disposition == .fatal)
    }

    @Test
    func `a resolved pin disagreeing with a manifest is stale`() {
        let entries = [
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("https://github.com/swift-ietf/swift-rfc-7578.git")!,
                document: "Package.swift",
                source: .manifest
            ),
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("https://github.com/swift-standards/swift-rfc-7578.git")!,
                document: "Package.resolved",
                source: .pin
            ),
        ]

        #expect(
            Package.Manifest.Identity.Conflict.findings(in: entries).first?.disposition == .stalePin
        )
    }

    @Test
    func `resolved locations are extracted by the package manager owner`() throws {
        let resolved =
            #"{"pins":[{"identity":"swift-rfc-7578","location":"https://github.com/swift-standards/swift-rfc-7578.git","state":{"revision":"abc","version":"1.0.0"}}],"version":2}"#

        let entries = try Package.Manifest.Identity.Conflict.entries(inResolved: resolved)

        #expect(entries.count == 1)
        #expect(entries.first?.identity == "swift-rfc-7578")
        #expect(entries.first?.source == .pin)
    }
}

extension `Package.Manifest.Identity.Conflict Tests`.Test.`Edge Case` {
    @Test
    func `equivalent URL spellings share one canonical location`() {
        let entries = [
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("https://GitHub.com/swift-ietf/swift-rfc-7578.git/")!,
                document: "Package.swift",
                source: .manifest
            ),
            Package.Manifest.Identity.Conflict.Entry(
                url: Package.Manifest.Dependency.Location("git@github.com:swift-ietf/swift-rfc-7578")!,
                document: "Package@swift-6.3.swift",
                source: .manifest
            ),
        ]

        #expect(Package.Manifest.Identity.Conflict.findings(in: entries).isEmpty)
    }

    @Test
    func `manifest extraction stays inside package calls`() {
        let source = """
            let unrelated = "https://github.com/elsewhere/swift-alpha.git"
            dependencies: [
                .package (url: "https://github.com/swift-molecules/swift-alpha.git", branch: "main")
            ]
            """

        let entries = Package.Manifest.Identity.Conflict.entries(
            in: source,
            document: "Package.swift"
        )
        #expect(entries.count == 1)
        #expect(entries.first?.identity == "swift-alpha")
    }

    @Test
    func `commented-out package clauses are not manifest entries`() {
        let source = """
            dependencies: [
                // .package(url: "https://github.com/swift-ietf/swift-alpha.git", branch: "main"),
                /* .package(url: "https://github.com/elsewhere/swift-alpha.git", branch: "main"), */
                .package(url: "https://github.com/swift-molecules/swift-alpha.git", branch: "main")
            ]
            """

        let entries = Package.Manifest.Identity.Conflict.entries(
            in: source,
            document: "Package.swift"
        )
        #expect(entries.count == 1)
        #expect(Package.Manifest.Identity.Conflict.findings(in: entries).isEmpty)
    }

    @Test
    func `a corrupt resolved file throws instead of reading as conflict-free`() {
        #expect(throws: Package.Manifest.Identity.Conflict.Error.resolved(document: "Package.resolved")) {
            try Package.Manifest.Identity.Conflict.entries(inResolved: #"{"pins":[{"#)
        }
        #expect(throws: Package.Manifest.Identity.Conflict.Error.resolved(document: "Package.resolved")) {
            try Package.Manifest.Identity.Conflict.entries(inResolved: #"{"version":2}"#)
        }
    }

    @Test
    func `version 1 resolved locations are extracted`() throws {
        let resolved =
            #"{"object":{"pins":[{"package":"swift-rfc-7578","repositoryURL":"https://github.com/swift-standards/swift-rfc-7578.git","state":{"branch":null,"revision":"abc","version":"1.0.0"}}]},"version":1}"#

        let entries = try Package.Manifest.Identity.Conflict.entries(inResolved: resolved)

        #expect(entries.count == 1)
        #expect(entries.first?.identity == "swift-rfc-7578")
    }
}

extension `Package.Manifest.Identity.Conflict Tests`.Test.`Edge Case` {
    @Test(arguments: [
        ("https://GitHub.com/a/b.git/", "github.com/a/b"),
        ("git@github.com:a/b.git", "github.com/a/b"),
        ("github.com/a/b", "github.com/a/b"),
        ("a@b", "a@b"),
        ("a:b", "a:b"),
        ("a:", "a:"),
        ("a@", "a@"),
        ("a@:", ""),
        ("a://", ""),
        ("://", ""),
        ("//", ""),
        (".git", ""),
    ])
    func `a location reads the same without its scheme, user and suffix`(url: Swift.String, canonical: Swift.String) throws {
        let location = try #require(Package.Manifest.Dependency.Location(url))
        #expect(Package.Manifest.Identity.Conflict.canonical(location) == canonical)
    }

    @Test
    func `findings and their entries stand in order`() throws {
        func entry(_ url: Swift.String, _ document: Swift.String) throws -> Package.Manifest.Identity.Conflict.Entry {
            .init(url: try #require(Package.Manifest.Dependency.Location(url)), document: document, source: .manifest)
        }
        let entries = [
            try entry("https://y.com/b", "1"), try entry("https://x.com/b", "3"), try entry("https://x.com/b", "2"),
            try entry("https://y.com/a", "1"), try entry("https://x.com/a", "1"), try entry("https://x.com/c", "1"),
        ]

        let findings = Package.Manifest.Identity.Conflict.findings(in: entries)

        #expect(findings.map(\.identity) == ["a", "b"])
        #expect(findings.last?.entries.map(\.document) == ["2", "3", "1"])
    }

    @Test(arguments: [
        ("a // b\nc", "a     \nc"),
        ("a /* b */ c", "a         c"),
        ("/* /* */ */c", "           c"),
        ("/* a\n*/b", "    \n  b"),
        (#""//" // a"#, #""//"     "#),
        (#""\"//" a"#, #""\"//" a"#),
        ("a / b * c /", "a / b * c /"),
        ("/*", "  "),
        ("/* *", "    "),
        ("/* /", "    "),
    ])
    func `comments are blanked and everything else keeps its place`(source: Swift.String, code: Swift.String) {
        #expect(Package.Manifest.Source.code(in: source) == code)
    }
}
