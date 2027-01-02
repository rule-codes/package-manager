#if SwiftSyntax
    import Git
    import Path
    import SwiftParser
    import SwiftSyntax
    import Testing

    import Package_Manager_Syntax

    @Suite struct `Package.Manifest.Declaration Tests` {
        static func manifest(_ text: Swift::String) -> Package.Manifest.Declaration { Package.Manifest.Declaration(tree: Parser.parse(source: text)) }

        static func targets(_ list: Swift::String, accessors: Swift::String = "") -> Package.Manifest.Declaration {
            manifest("let package = Package(name: \"sample\", targets: [\(list)])\n\(accessors)")
        }

        static func edges(_ list: Swift::String, accessors: Swift::String = "") -> [Package.Manifest.Declaration.Edge] {
            targets(".target(name: \"Sample\", dependencies: [\(list)])", accessors: accessors).targets.first?.edges ?? []
        }

        static func shape(_ list: Swift::String, accessors: Swift::String = "") -> Swift::String? {
            targets(".target(name: \"Sample\", dependencies: [\(list)])", accessors: accessors).unhandledSourceShape
        }

        static func dependency(_ call: Swift::String) throws -> Package.Manifest.Declaration.Dependency {
            let manifest = manifest("let package = Package(name: \"sample\", dependencies: [\(call)])")
            #expect(manifest.dependencies.count == 1)
            return try #require(manifest.dependencies.first)
        }

        static func text(at position: AbsolutePosition?, in text: Swift::String) throws -> Swift::String {
            let offset = try #require(position).utf8Offset
            return Swift::String(decoding: text.utf8.dropFirst(offset), as: UTF8.self)
        }

        @Test func `a package's name and its position are read, through an accessor too`() throws {
            let text = "let package = Package( name: .sample)\nextension String { static let sample = \"sample\" }"
            let manifest = Self.manifest(text)
            #expect(manifest.name == "sample")
            #expect(try Self.text(at: manifest.position, in: text).hasPrefix(".sample)"))
            #expect(manifest.unhandledSourceShape == nil)
            let bare = Self.manifest("let package = Package(targets: [])")
            #expect(bare.name == nil)
            #expect(bare.position == nil)
            #expect(Self.manifest("let package = Other(name: \"sample\")").name == nil)
        }

        @Test func `a library and an executable are listed apart, each with its targets and whether it is dynamic`() throws {
            let text = """
                let package = Package(
                    name: "sample",
                    products: [
                        .library(name: "Sample", type: .dynamic, targets: ["Sample", .core]),
                        .library(name: "Static", type: .static, targets: ["Sample"]),
                        .library(name: "Plain", targets: []),
                        .executable(name: "tool", targets: ["Tool"]),
                        .library(targets: ["Unnamed"]),
                        .library(name: "Untargeted"),
                    ]
                )
                extension Swift.String { static var core: Self { "Sample Core" } }
                """
            let manifest = Self.manifest(text)
            #expect(manifest.products.map(\.name) == ["Sample", "Static", "Plain"])
            #expect(manifest.products.map(\.targets) == [["Sample", "Sample Core"], ["Sample"], []])
            #expect(manifest.products.map(\.dynamic) == [true, false, false])
            #expect(manifest.executables.map(\.name) == ["tool"])
            #expect(manifest.executables.map(\.targets) == [["Tool"]])
            #expect(try Self.text(at: manifest.products.first?.position, in: text).hasPrefix("\"Sample\", type"))
            #expect(manifest.unhandledSourceShape == nil)
        }

        @Test func `a product whose targets are computed is left out, and the declaration says so`() {
            let manifest = Self.manifest("let package = Package(products: [.library(name: \"A\", targets: all), .library(name: \"B\", targets: rest)])")
            #expect(manifest.products.isEmpty)
            #expect(manifest.unhandledSourceShape == "computed product targets 'all'")
        }

        @Test func `each factory gives its kind of target, and a target of C says so`() throws {
            let text = """
                let package = Package(name: "sample", targets: [
                    .target(name: "Sample"),
                    .macro(name: "Sample Macro"),
                    .executableTarget(name: "Tool"),
                    .testTarget(name: "Sample Tests"),
                    .systemLibrary(name: "CSystem"),
                    .binaryTarget(name: "Binary", path: "Binary.xcframework"),
                    .target(name: "CHeaders", publicHeadersPath: "include"),
                    .target(name: "CSample", cSettings: []),
                    .target(name: "CXXSample", cxxSettings: []),
                    .target(x, name: "Plain"),
                    .plugin(name: "Plugin", capability: .buildTool()),
                    .target(path: "Unnamed"),
                ])
                """
            let manifest = Self.manifest(text)
            #expect(
                manifest.targets.map(\.name)
                    == ["Sample", "Sample Macro", "Tool", "Sample Tests", "CSystem", "Binary", "CHeaders", "CSample", "CXXSample", "Plain", "Plugin"]
            )
            #expect(manifest.targets.map(\.kind) == [.regular, .macro, .executable, .test, .system, .binary, .regular, .regular, .regular, .regular, .plugin])
            #expect(manifest.targets.filter(\.c).map(\.name) == ["CSystem", "CHeaders", "CSample", "CXXSample"])
            #expect(try Self.text(at: manifest.targets.first?.position, in: text).hasPrefix("\"Sample\")"))
        }

        @Test func `a plugin that is used, or is a product, is no target`() {
            let manifest = Self.manifest(
                """
                let package = Package(name: "sample", products: [.plugin(name: "Open", targets: ["Open"])], targets: [
                    .target(name: "Sample", plugins: [.plugin(name: "Open")]), .plugin(name: "Open", capability: .buildTool(), dependencies: ["Tool"]),
                ])
                """
            )
            #expect(manifest.targets.map(\.name) == ["Sample", "Open"])
            #expect(manifest.target(named: "Open")?.edges.map(\.reference) == [.product("Tool", package: "Tool")])
            #expect(manifest.target(named: "Open")?.folder?.string == "Plugins/Open")
        }

        @Test func `a target stands where it says, else in the folder of its kind`() {
            let manifest = Self.targets(".target(name: \"A\", path: \"Elsewhere/A\"), .target(name: \"B\"), .testTarget(name: \"B Tests\"), .target(name: \"C\", path: place)")
            #expect(manifest.targets.map(\.path?.string) == ["Elsewhere/A", nil, nil, nil])
            #expect(manifest.targets.map { $0.folder?.string } == ["Elsewhere/A", "Sources/B", "Tests/B Tests", "Sources/C"])
        }

        @Test func `each way to name a dependency of a target gives its edge`() throws {
            let edges = Self.edges(
                "\"Core\", .target(name: \"Core\"), .byName(name: \"Core\"), .byName(\"Text\"), .product(name: \"Byte\", package: \"byte\"), .product(name: \"Byte\"), .shared",
                accessors: """
                    extension Target.Dependency {
                        static let shared: Self = .product(name: .shared, package: "shared")
                    }
                    extension String { static let shared = "Shared" }
                    let core = Target.target(name: "Core")
                    """
            )
            #expect(
                edges.map(\.reference) == [
                    .target("Core"), .target("Core"), .target("Core"), .product("Text", package: "Text"), .product("Byte", package: "byte"),
                    .product("Byte", package: "Byte"), .product("Shared", package: "shared"),
                ]
            )
            #expect(!edges.contains { $0.gated })
        }

        @Test func `an edge stands at its element, and names the traits it waits for`() throws {
            let text = """
                let package = Package(name: "sample", targets: [
                    .target(name: "Sample", dependencies: [
                        .product(name: "Byte", package: "byte", condition: .when(traits: ["Byte", .text])),
                        .target(name: "Core", condition: .when(platforms: [.linux])),
                        .target(name: "Rest", condition: always),
                        .target(name: "Last", condition: .unless(traits: ["Byte"])),
                    ])
                ])
                extension String { static let text = "Text" }
                """
            let edges = try #require(Self.manifest(text).targets.first).edges
            #expect(edges.map(\.traits) == [["Byte", "Text"], [], [], []])
            #expect(edges.map(\.gated) == [true, false, false, false])
            #expect(try Self.text(at: edges.first?.position, in: text).hasPrefix(".product(name: \"Byte\""))
        }

        @Test(arguments: [
            ("\"\\(name)\"", "interpolated target dependency '\"\\(name)\"'"),
            (".shared", "unresolved target dependency accessor 'shared'"),
            ("name", "unhandled target dependency 'name'"),
            (".other(name: \"A\")", "unhandled target dependency '.other(name: \"A\")'"),
            (".target(name: .shared)", "unresolved manifest string accessor 'shared'"),
            (".product(name: .shared, package: \"a\")", "unresolved manifest string accessor 'shared'"),
        ])
        func `a dependency that cannot be read is left out, and the first is named`(list: Swift::String, shape: Swift::String) {
            #expect(Self.edges(list).isEmpty)
            #expect(Self.shape(list) == shape)
            #expect(Self.shape(list + ", last") == shape)
        }

        @Test func `a dependency without a name is left out in silence`() {
            #expect(Self.edges(".target(condition: nil), .product(package: \"a\")").isEmpty)
            #expect(Self.shape(".target(condition: nil), .product(package: \"a\")") == nil)
        }

        @Test func `an accessor that names itself ends`() {
            let accessors = "extension Target.Dependency { static let a: Self = .b\nstatic let b: Self = .a }"
            #expect(Self.edges(".a", accessors: accessors).isEmpty)
            #expect(Self.shape(".a", accessors: accessors) == "unresolved target dependency accessor 'a'")
        }

        @Test func `what a test target cannot say is no gap of the manifest, but what another target cannot say is`() {
            #expect(Self.targets(".testTarget(name: \"A Tests\", dependencies: all)").unhandledSourceShape == nil)
            #expect(Self.targets(".target(name: \"A\", dependencies: all)").unhandledSourceShape == "computed target dependencies 'all'")
            let both = Self.targets(".target(name: \"A\", dependencies: all), .testTarget(name: \"A Tests\", dependencies: rest), .target(name: \"B\", dependencies: last)")
            #expect(both.targets.map(\.name) == ["A", "A Tests", "B"])
            #expect(both.unhandledSourceShape == "computed target dependencies 'all'")
        }

        @Test func `a dependency is known by the last part of its address, in lower case`() throws {
            let address = try Self.dependency(".package(url: \"https://github.com/Rule-Codes/Byte.git\", branch: \"main\")")
            #expect(address.identity == "byte")
            #expect(address.address == .url("https://github.com/Rule-Codes/Byte.git"))
            #expect(address.location == Git.Remote.Location(rawValue: "https://github.com/Rule-Codes/Byte.git"))
            #expect(address.location != nil)
            #expect(address.path == nil)
            #expect(address.name == nil)
            #expect(!address.traits)
            #expect(address.requested.isEmpty)
            #expect(address.position.utf8Offset == "let package = Package(name: \"sample\", dependencies: [".utf8.count)

            let folder = try Self.dependency(".package(name: \"Near\", path: \"../Near.By\")")
            #expect(folder.identity == "near.by")
            #expect(folder.name == "near")
            #expect(folder.path?.string == "../Near.By")
            #expect(folder.location == nil)

            let registry = try Self.dependency(".package(id: \"Rule.Byte\", from: \"1.0.0\")")
            #expect(registry.identity == "byte")
            #expect(registry.location == nil)
            #expect(registry.path == nil)
        }

        @Test(arguments: [(".package(x, url: \"a/Byte\")", "byte"), (".package(url: \"/\")", ""), (".package(id: \".\")", "")])
        func `an address is found among other arguments, and one without a last part gives no name`(call: Swift::String, identity: Swift::String) throws {
            #expect(try Self.dependency(call).identity == identity)
        }

        @Test func `a dependency without a readable address is left out`() {
            #expect(Self.manifest("let package = Package(dependencies: [.package(url: address, branch: \"main\"), .package(name: \"a\")])").dependencies.isEmpty)
        }

        @Test func `the traits a dependency is asked for are the names it states`() throws {
            let call = ".package(url: \"https://a.b/c\", branch: \"main\", traits: [\"A\", .trait(name: \"B\", condition: nil), .defaults, .other(name: \"C\"), \"\\(d)\", .trait(name: e)])"
            let named = try Self.dependency(call)
            #expect(named.traits)
            #expect(named.requested == ["A", "B"])
            let computed = try Self.dependency(".package(url: \"https://a.b/c\", branch: \"main\", traits: all)")
            #expect(computed.traits)
            #expect(computed.requested.isEmpty)
        }

        @Test func `the package a plugin comes from is noted`() {
            let manifest = Self.targets(".target(name: \"A\", plugins: [.plugin(name: \"P\", package: \"Tool\"), .plugin(name: \"Q\")])")
            #expect(manifest.pluginPackages == ["tool"])
        }

        @Test func `a package's traits, its defaults and what a trait turns on`() {
            let manifest = Self.manifest(
                """
                let package = Package(name: "sample", traits: [
                    "Plain",
                    .trait(name: "A", enabledTraits: ["B"]),
                    .trait(name: "B", enabledTraits: ["A", "C"]),
                    .trait(name: "C"),
                    .trait(name: "Off"),
                    .trait(description: "unnamed", enabledTraits: ["C"]),
                    .default(enabledTraits: ["A"]),
                    rest,
                ])
                """
            )
            #expect(manifest.traits == ["Plain", "A", "B", "C", "Off"])
            #expect(manifest.defaults == ["A"])
            #expect(manifest.enabled == ["A": ["B"], "B": ["A", "C"]])
            #expect(manifest.defaultTraits == ["A", "B", "C"])
            #expect(Self.manifest("let package = Package(name: \"sample\", traits: all)").traits.isEmpty)
        }

        @Test func `a target is found by its name`() {
            let manifest = Self.targets(".target(name: \"A\"), .target(name: \"B\")")
            #expect(manifest.target(named: "B")?.name == "B")
            #expect(manifest.target(named: "Absent") == nil)
        }

        @Test func `the files a target leaves out or copies are named as written`() {
            let manifest = Self.targets(
                """
                .target(name: "A", exclude: ["Notes", .left], resources: [.copy("Data"), .embedInCode("Key.txt"), .process("Images"), other]),
                .target(name: "B", exclude: all),
                """,
                accessors: "extension String { static let left = \"Left.swift\" }"
            )
            #expect(manifest.targets.map(\.excluded) == [["Notes", "Left.swift"], []])
            #expect(manifest.targets.map(\.copied) == [["Data", "Key.txt"], []])
        }

        @Test func `the macros a target implements`() {
            let manifest = Self.targets(
                """
                .target(name: "Core"),
                .macro(name: "M", dependencies: ["Core", .product(name: "S", package: "s")]),
                .target(name: "Front", dependencies: ["M"]),
                .testTarget(name: "M Tests", dependencies: ["M"]),
                .macro(name: "N"),
                .target(name: "Other", dependencies: ["Core"]),
                """
            )
            #expect(manifest.macros(implementedBy: "Core") == ["M"])
            #expect(manifest.macros(implementedBy: "Front") == [])
        }
    }
#endif
