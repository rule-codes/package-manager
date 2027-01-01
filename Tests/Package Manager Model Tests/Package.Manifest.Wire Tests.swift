import Foundation
import Git
import IETF_RFC_3986
import Package_Registry
import Path
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests` {
    @Suite struct Wire {}
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Wire {

    private func decode<Value: Decodable>(_ type: Value.Type, _ json: Swift::String) throws -> Value {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    @Test
    func `a trait without enabled traits enables none`() throws {
        #expect(try decode(Package.Manifest.Trait.self, #"{"name":"Extra"}"#).enabledTraits.isEmpty)
    }

    @Test
    func `a revision requirement keeps its object through the wire form`() throws {
        let requirement = Package.Requirement.revision(try Git.Object.ID("9bbec44787745de50bc80ed8191d055ba51ed2b5"))

        let wire = try Package.Manifest._RequirementWire(from: requirement)
        let read = try JSONDecoder().decode(Package.Manifest._RequirementWire.self, from: try JSONEncoder().encode(wire))

        #expect(try Package.Requirement(read) == requirement)
    }

    @Test
    func `a version that does not parse is refused`() {
        #expect(throws: DecodingError.self) {
            _ = try Package.Manifest._parseSemantic("one")
        }
        #expect(throws: DecodingError.self) {
            _ = try decode(Package.Manifest._ToolsVersionWire.self, #"{"_version":"6.4.0 and more"}"#)
        }
    }

    @Test
    func `a checkout pinned to a version keeps it`() throws {
        let checkout = try decode(
            Package.Resolution.Checkout.self,
            #"{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","version":"1.2.3"}"#
        )

        #expect(checkout.pin == .version(.init(major: 1, minor: 2, patch: 3)))
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Wire {

    private func text(_ value: some Encodable) throws -> Swift::String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return Swift::String(decoding: try encoder.encode(value), as: Swift::UTF8.self)
    }

    private func version(
        _ major: Swift::UInt,
        _ minor: Swift::UInt,
        _ patch: Swift::UInt = 0
    ) -> Version.Semantic {
        Version.Semantic(major: .init(major), minor: .init(minor), patch: .init(patch))
    }

    private static let revision = "9bbec44787745de50bc80ed8191d055ba51ed2b5"

    @Test(arguments: [
        #"{"kind":"url","url":"http://[","requirement":{"kind":"branch","branch":"main"}}"#,
        #"{"kind":"url","url":"https://example.com/a","requirement":{"kind":"branch","branch":"a..b"}}"#,
        #"{"kind":"url","url":"https://example.com/a","requirement":{"kind":"revision","revision":"main"}}"#,
        #"{"kind":"url","url":"https://example.com/a","requirement":{"kind":"exact","version":"1.2.3 and more"}}"#,
        #"{"kind":"registry","identity":"a.b.c","requirement":{"kind":"exact","version":"1.2.3"}}"#,
    ])
    func `a source with text that is no location or requirement is refused`(_ json: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Dependency.Source.self, json) }
    }

    @Test
    func `a registry source is written with its identifier as one text`() throws {
        let source = Package.Dependency.Source.registry(try Package.Registry.Identifier("Apple.example"), .branch("main"))
        let text = Swift::String(decoding: try JSONEncoder().encode(source), as: UTF8.self)
        #expect(text.contains(#""identity":"Apple.example""#))
        #expect(try decode(Package.Dependency.Source.self, text) == source)
    }

    @Test
    func `each source says its kind`() throws {
        #expect(Package.Dependency.Source.path("a").kind == .path)
        #expect(try Package.Dependency.Source.url(URI("https://example.com/a"), .exact(version(1, 0))).kind == .url)
    }

    @Test(arguments: [
        #"{"fileSystem":[{"identity":"a"}]}"#,
        #"{"registry":[{"identity":"","requirement":{"exact":["1.0.0"]}}]}"#,
        #"{"registry":[{"identity":"no-scope","requirement":{"exact":["1.0.0"]}}]}"#,
        #"{"registry":[{"identity":"-a.b","requirement":{"exact":["1.0.0"]}}]}"#,
        #"{"registry":[{"identity":"a.b.c","requirement":{"exact":["1.0.0"]}}]}"#,
        #"{"registry":[{"identity":"a.b","requirement":{}}]}"#,
        #"{"registry":[{"identity":"a.b","requirement":{"exact":["1.0.0+"]}}]}"#,
    ])
    func `an evaluated dependency that names nothing to fetch is refused`(_ json: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Dependency.Evaluation.self, json) }
    }

    @Test
    func `a path that holds a NUL is refused where the manifest needs a path`() {
        #expect(throws: DecodingError.self) {
            _ = try Package.Manifest._dependency(
                Package.Dependency.Evaluation(source: .fileSystem(identity: .init("a"), path: "a\0b"))
            )
        }
    }

    @Test(arguments: [#"{"library":[]}"#, #"{"library":["shared"]}"#, #"{"framework":null}"#])
    func `a product kind SwiftPM does not have is refused`(_ json: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Manifest.Product.Kind.self, json) }
    }

    @Test
    func `a product kind is written as SwiftPM writes it`() throws {
        #expect(try text(Package.Manifest.Product.Kind.library(.automatic)) == #"{"library":["automatic"]}"#)
        #expect(try text(Package.Manifest.Product.Kind.executable) == #"{"executable":null}"#)
        #expect(try text(Package.Manifest.Product.Kind.plugin) == #"{"plugin":null}"#)
    }

    @Test
    func `a target kind SwiftPM does not have is refused`() {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Manifest.Target.self, #"{"name":"A","type":"unit"}"#) }
    }

    @Test
    func `a target is written without the fields it leaves empty`() throws {
        #expect(
            try text(Package.Manifest.Target(name: "A", kind: .regular))
                == #"{"dependencies":[],"name":"A","type":"regular"}"#
        )
        #expect(
            try text(
                Package.Manifest.Target(
                    name: "A",
                    kind: .test,
                    path: "a",
                    exclude: ["b"],
                    sources: ["c"],
                    settings: [.init(platforms: ["linux"], traits: ["Z", "B"])]
                )
            )
                == #"{"dependencies":[],"exclude":["b"],"name":"A","path":"a","settings":[{"condition":{"platformNames":["linux"],"traits":["B","Z"]}}],"sources":["c"],"type":"test"}"#
        )
    }

    @Test
    func `a target dependency is written as SwiftPM writes it`() throws {
        typealias Dependency = Package.Manifest.Target.Dependency
        #expect(try text(Dependency.product(name: "A", package: "a")) == #"{"product":["A","a",null,null]}"#)
        #expect(try text(Dependency.target(name: "A")) == #"{"target":["A",null]}"#)
        #expect(try text(Dependency.byName("A")) == #"{"byName":["A",null]}"#)
        #expect(throws: DecodingError.self) { _ = try decode(Dependency.self, #"{"plugin":["A"]}"#) }
    }

    @Test(arguments: [
        #"{"product":["A","a",null,{"platformNames":["linux"]}]}"#,
        #"{"product":["A","a",{"B":"C"},{"platformNames":["linux"]}]}"#,
        #"{"target":["A",{"platformNames":["linux"]}]}"#,
        #"{"byName":["A",{"platformNames":["linux"]}]}"#,
    ])
    func `the condition of a target dependency is read from its place`(_ json: Swift::String) throws {
        let wire = try decode(Package.Manifest.Target._DependencyWire.self, json)
        #expect(wire.condition?.platforms == ["linux"])
        #expect(try decode(Package.Manifest.Target.Dependency.self, json) == wire.dependency)
    }

    @Test(arguments: [#"{"product":["A","a"]}"#, #"{"product":["A","a",null]}"#, #"{"target":["A"]}"#, #"{"byName":["A"]}"#])
    func `a target dependency may leave its condition out`(_ json: Swift::String) throws {
        #expect(try decode(Package.Manifest.Target._DependencyWire.self, json).condition == nil)
    }

    @Test
    func `a requirement is written as SwiftPM writes it`() throws {
        typealias Wire = Package.Manifest._RequirementWire
        #expect(try text(Wire(from: .exact(version(1, 2, 3)))) == #"{"exact":["1.2.3"]}"#)
        #expect(try text(Wire(from: version(1, 2)..<version(1, 5))) == #"{"range":[{"lowerBound":"1.2.0","upperBound":"1.5.0"}]}"#)
        #expect(try text(Wire(from: .branch("main"))) == #"{"branch":["main"]}"#)
        #expect(try text(Wire(from: .revision(Git.Object.ID(Self.revision)))) == "{\"revision\":[\"\(Self.revision)\"]}")
    }

    @Test
    func `the version after the last one has no wire form`() throws {
        typealias Wire = Package.Manifest._RequirementWire
        let last = version(.max, .max)
        #expect(throws: EncodingError.self) { _ = try Wire(from: .from(last)) }
        #expect(throws: EncodingError.self) { _ = try Wire(from: .upToNextMajor(from: last)) }
        #expect(throws: EncodingError.self) { _ = try Wire(from: .upToNextMinor(from: last)) }

        let before = version(.max - 1, .max - 1)
        #expect(try Wire(from: .from(before)).range?.first?.upperBound == "\(Swift::UInt.max).0.0")
        #expect(try Wire(from: .upToNextMinor(from: before)).range?.first?.upperBound == "\(Swift::UInt.max - 1).\(Swift::UInt.max).0")
    }

    @Test
    func `each requirement keeps its kind and bounds`() throws {
        let requirements: [Package.Requirement] = [
            .upToNextMajor(from: version(1, 2)),
            .upToNextMinor(from: version(1, 2)),
            .range(.init(lower: .exclusive(version(1, 0)), upper: .inclusive(version(2, 0)))),
            .range(.init(lower: .inclusive(version(1, 0)), upper: .exclusive(version(2, 0)))),
        ]
        for requirement in requirements {
            #expect(try decode(Package.Requirement.self, text(requirement)) == requirement)
        }
        #expect(throws: EncodingError.self) {
            _ = try text(Package.Requirement.range(.init(lower: .inclusive(version(1, 0)), upper: .unbounded)))
        }
    }

    @Test(arguments: [#"{"_version":"six"}"#, #"{"_version":""}"#])
    func `a tools version that is no version is refused`(_ json: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Manifest._ToolsVersionWire.self, json) }
    }

    @Test(arguments: [#"{"platformName":"beos","version":"1.0"}"#, #"{"platformName":"macos","version":"tahoe"}"#])
    func `a platform or version SwiftPM does not have is refused`(_ json: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Platform.Deployment.self, json) }
    }

    @Test(arguments: ["one", "1.2.3 and more", "1.2"])
    func `a checkout pinned to text that is no version is refused`(_ version: Swift::String) {
        #expect(throws: DecodingError.self) { _ = try decode(Package.Resolution.Checkout.self, "{\"revision\":\"\(Self.revision)\",\"version\":\"\(version)\"}") }
    }

    @Test
    func `a manifest is written with the platforms it states`() throws {
        let tools = try #require(Version.Tools(parsing: "6.4"))
        let bare = Package.Manifest(name: "a", toolsVersion: tools)
        #expect(try !text(bare).contains("platforms"))
        let stated = Package.Manifest(name: "a", toolsVersion: tools, platforms: [.init(platform: .macOS, version: tools)])
        #expect(try decode(Package.Manifest.self, text(stated)) == stated)
    }
}
