import Byte
import Git
import IETF_RFC_3986
import Package_Registry
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests` {
    @Suite struct Source {}
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Source {

    @Test
    func `each way to state a source gives its requirement`() throws {
        let url = try URI("https://example.com/alpha")
        let identity = try Package.Registry.Identifier("scope.name")
        let object = try Git.Object.ID("9bbec44787745de50bc80ed8191d055ba51ed2b5")
        let branch = Git.Branch("main")

        #expect(Package.Dependency.Source.url(url, exact: .init(major: 1, minor: 0, patch: 0)) == .url(url, .exact(.init(major: 1, minor: 0, patch: 0))))
        #expect(Package.Dependency.Source.url(url, branch: branch) == .url(url, .branch(branch)))
        #expect(Package.Dependency.Source.url(url, revision: object) == .url(url, .revision(object)))
        #expect(Package.Dependency.Source.registry(identity, exact: .init(major: 1, minor: 0, patch: 0)) == .registry(identity, .exact(.init(major: 1, minor: 0, patch: 0))))
        #expect(Package.Dependency.Source.registry(identity, exact: .init(major: 1, minor: 0, patch: 0)).kind == .registry)
    }

    @Test(arguments: [".package(url:", ".package(path:", ".package(id:"])
    func `a clause cut off after a label is malformed and keeps its line`(
        source: Swift.String
    )
        throws(Package.Dependency.Declaration.Parser.Error)
    {
        let declarations = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))

        #expect(declarations == [.malformed("package declaration has no closing parenthesis", line: 1)])
        #expect(declarations.map(\.line) == [1])
    }

    @Test
    func `an empty string and a raw string are read to their end`() throws(Package.Dependency.Declaration.Parser.Error) {
        let source = ##".package(url: "") .package(path: #"a"b"#)"##

        let declarations = try Package.Dependency.Declaration.Parser().parse([Byte](utf8: source))

        #expect(declarations == [.url("", line: 1), .path("a\"b", line: 1)])
    }

    @Test
    func `each failure says what it is and where`() {
        #expect(
            [
                Package.Dependency.Declaration.Parser.Error.invalidUTF8,
                .unterminatedBlockComment(line: 2),
                .unterminatedString(line: 3),
            ].map(\.description) == [
                "manifest is not UTF-8",
                "unterminated block comment beginning at line 2",
                "unterminated string literal beginning at line 3",
            ]
        )
    }
}
