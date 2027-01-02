#if SwiftSyntax
    import Git
    import Package_Registry
    import Path
    import Testing

    import Package_Manager_Syntax

    @Suite struct `Package.Manifest.Published Tests` {
        static func patch(_ number: Swift::UInt) -> Version.Semantic { Version.Semantic(major: 0, minor: 0, patch: .init(number)) }

        static func published(
            _ text: Swift::String,
            at requirement: Package.Requirement = .from(patch(7))
        ) throws(Package.Manifest.Published.Error) -> Package.Manifest.Published {
            try Package.Manifest.Published(text) { address in
                guard case .url(let url) = address, url.contains("/acme/"), let id = try? Package.Registry.Identifier("acme.\(address.identity)") else { return nil }
                return (id, requirement)
            }
        }

        static let whole = """
            // swift-tools-version: 6.1
            import PackageDescription

            let package = Package(
                name: "trunk",
                products: [
                    .library(name: "Trunk", targets: ["Trunk"]),
                    .library(name: "Trunk Test Support", targets: ["Trunk Test Support"]),
                ],
                traits: [.trait(name: "Extra")],
                dependencies: [
                    .package(url: "https://example.com/acme/leaf", branch: "main", traits: ["Green"]),
                    .package(
                        url: "https://example.com/acme/extra.git",
                        branch: "main"
                    ),
                    .package(url: "https://example.com/acme/checks", branch: "main"),
                    .package(url: "https://example.com/other/syntax", "1.0.0"..<"2.0.0"),
                ],
                targets: [
                    .target(
                        name: "Trunk",
                        dependencies: [
                            .product(name: "Leaf", package: "leaf"),
                            .product(name: "Extra", package: "extra", condition: .when(traits: ["Extra"])),
                            .target(name: "Trunk Macros"),
                        ]
                    ),
                    .macro(name: "Trunk Macros", dependencies: [.product(name: "Syntax", package: "syntax")]),
                    .target(name: "Trunk Test Support", dependencies: ["Trunk"], path: "Tests/Support"),
                    .executableTarget(name: "Trunk Trial", dependencies: [.target(name: "Trunk")], path: "Tests/Trial"),
                    .testTarget(
                        name: "Trunk Tests",
                        dependencies: [.target(name: "Trunk"), .product(name: "Checks", package: "checks")],
                        resources: [.copy("Fixtures")]
                    ),
                ]
            )

            for target in package.targets { target.swiftSettings = [] }
            """

        @Test func `a dependency takes its id and version, and what no product reaches is gone`() throws {
            #expect(
                try Self.published(Self.whole).text == """
                    // swift-tools-version: 6.1
                    import PackageDescription

                    let package = Package(
                        name: "trunk",
                        products: [
                            .library(name: "Trunk", targets: ["Trunk"]),
                            .library(name: "Trunk Test Support", targets: ["Trunk Test Support"]),
                        ],
                        traits: [.trait(name: "Extra")],
                        dependencies: [
                            .package(id: "acme.leaf", from: "0.0.7", traits: ["Green"]),
                            .package(
                                id: "acme.extra", from: "0.0.7"
                            ),
                            .package(url: "https://example.com/other/syntax", "1.0.0"..<"2.0.0"),
                        ],
                        targets: [
                            .target(
                                name: "Trunk",
                                dependencies: [
                                    .product(name: "Leaf", package: "acme.leaf"),
                                    .product(name: "Extra", package: "acme.extra", condition: .when(traits: ["Extra"])),
                                    .target(name: "Trunk Macros"),
                                ]
                            ),
                            .macro(name: "Trunk Macros", dependencies: [.product(name: "Syntax", package: "syntax")]),
                            .target(name: "Trunk Test Support", dependencies: ["Trunk"], path: "Tests/Support"),
                        ]
                    )

                    for target in package.targets { target.swiftSettings = [] }
                    """
            )
        }

        @Test(arguments: [
            ("Package.swift", true), ("LICENSE.md", true), ("Sources/Trunk/Trunk.swift", true), ("Sources/Trunk Macros/Macro.swift", true),
            ("Tests/Support/Laws.swift", true), ("Tests/Trial/main.swift", false), ("Tests/Trunk Tests/Fixtures/one.json", false),
            ("Tests/Allocations/Trunk.swift", false), (".github/workflows/ci.yml", false), ("Sources/Trunkless/a.swift", false),
        ])
        func `a file stays at the root, and in the folder of a target that stays`(_ file: Swift::String, _ stays: Swift::Bool) throws {
            #expect(try Self.published(Self.whole).holds(try Path::Path(validating: file)) == stays)
        }

        @Test func `a file belongs to the nearest folder of a target`() throws {
            let published = try Self.published(
                """
                let package = Package(name: "a", products: [.library(name: "A", targets: ["A"])], targets: [
                    .target(name: "A", path: "."), .testTarget(name: "A Tests", path: "./Tests"),
                ])
                """
            )
            #expect(published.holds(try Path::Path(validating: "Anything/a.swift")))
            #expect(!published.holds(try Path::Path(validating: "Tests/a.swift")))
        }

        @Test func `a plugin that a target uses stays, and its package too`() throws {
            let text = """
                let package = Package(
                    name: "a",
                    products: [.library(name: "A", targets: ["A"]), .plugin(name: "Open", targets: ["Open"])],
                    dependencies: [.package(url: "https://example.com/acme/maker", branch: "main")],
                    targets: [
                        .target(name: "A", plugins: [.plugin(name: "Make", package: "maker"), .plugin(name: "Own")]),
                        .plugin(name: "Own", capability: .buildTool(), dependencies: ["Tool"]),
                        .plugin(name: "Open", capability: .buildTool()),
                        .plugin(name: "Rest", capability: .buildTool()),
                        .executableTarget(name: "Tool"),
                    ]
                )
                """
            let published = try Self.published(text)
            let wanted =
                text
                .replacing(#"url: "https://example.com/acme/maker", branch: "main""#, with: #"id: "acme.maker", from: "0.0.7""#)
                .replacing(#"package: "maker""#, with: #"package: "acme.maker""#)
                .replacing("\n        .plugin(name: \"Rest\", capability: .buildTool()),", with: "")
            #expect(published.text == wanted)
            #expect(published.holds(try Path::Path(validating: "Plugins/Own/plugin.swift")))
            #expect(published.holds(try Path::Path(validating: "Sources/Tool/main.swift")))
            #expect(!published.holds(try Path::Path(validating: "Plugins/Rest/plugin.swift")))
        }

        static func taking(_ dependency: Swift::String, _ product: Swift::String = #".product(name: "B", package: "b")"#) -> Swift::String {
            """
            let package = Package(name: "a", products: [.library(name: "A", targets: ["A"])], dependencies: [\(dependency)], targets: [
                .target(name: "A", dependencies: [\(product)]),
            ])
            """
        }

        static let byBranch = #".package(url: "https://example.com/acme/b", branch: "main")"#

        @Test(arguments: [
            (Package.Requirement.exact(patch(7)), #"exact: "0.0.7""#), (.upToNextMinor(from: patch(7)), #".upToNextMinor(from: "0.0.7")"#),
            (patch(7)..<patch(8), #""0.0.7"..<"0.0.8""#),
            (.range(.init(lower: .inclusive(patch(7)), upper: .inclusive(patch(8)))), #""0.0.7"..."0.0.8""#),
        ])
        func `a requirement is written as a manifest writes it`(_ requirement: Package.Requirement, _ written: Swift::String) throws {
            #expect(try Self.published(Self.taking(Self.byBranch), at: requirement).text.contains(#".package(id: "acme.b", \#(written))"#))
        }

        @Test(arguments: [
            #".package(url: "https://example.com/other/b", from: "1.0.0")"#, #".package(id: "other.b", exact: "1.0.0")"#,
        ])
        func `a dependency by version without an id stays as it is`(_ dependency: Swift::String) throws {
            #expect(try Self.published(Self.taking(dependency)).text == Self.taking(dependency))
        }

        @Test(arguments: [
            #".package(url: "https://example.com/other/b", branch: "main")"#, #".package(path: "../b")"#,
            #".package(url: "https://example.com/other/b", revision: "0123456789012345678901234567890123456789")"#,
        ])
        func `a dependency without a version and without an id is refused by name`(_ dependency: Swift::String) {
            #expect(throws: Package.Manifest.Published.Error.unversioned(dependency: dependency)) { try Self.published(Self.taking(dependency)) }
        }

        @Test func `an id is never given a branch`() throws {
            let branch = try #require(Git.Branch(rawValue: "main"))
            #expect(throws: Package.Manifest.Published.Error.unversioned(dependency: Self.byBranch)) {
                try Self.published(Self.taking(Self.byBranch), at: .branch(branch))
            }
        }

        @Test func `a product behind an accessor is named by the id too`() throws {
            let accessor = "\nextension Target.Dependency { static let b: Self = .product(name: \"B\", package: \"b\") }"
            let text = try Self.published(Self.taking(Self.byBranch, ".b") + accessor).text
            #expect(text.hasSuffix("static let b: Self = .product(name: \"B\", package: \"acme.b\") }"))
        }

        @Test(arguments: [
            "let other = 1", "let package = Package(name: \"a\", targets: all)", "let package = Package(name: \"a\", targets: [sample])",
            "let package = Package(name: \"a\", products: [.library(name: \"A\", targets: all)])", taking("shared"),
            "let package = Package(name: \"a\", targets: [.target(name: \"A\", path: place)])", taking(byBranch, "\"B\""),
        ])
        func `a manifest whose shape is not read is refused`(_ text: Swift::String) {
            #expect {
                try Self.published(text)
            } throws: { error in
                if case .unread = error as? Package.Manifest.Published.Error { true } else { false }
            }
        }
    }
#endif
