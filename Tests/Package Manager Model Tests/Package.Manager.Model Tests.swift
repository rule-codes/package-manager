import Foundation
import IETF_RFC_3986
import Package_Manager_Model
import Package_Registry
import Path
import Testing
import URI

@testable import Git

enum `Package.Manager.Model Tests` {}

extension `Package.Manager.Model Tests` {
    @Suite
    struct `Package Manager Model Tests` {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests` {
    @Suite struct `Codable Round-Trip` {}
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Codable Round-Trip` {
    @Test
    func `Package.Requirement.from round-trips through JSON`() throws {
        let requirement: Package.Requirement = .from(Version.Semantic(major: 1, minor: 5, patch: 0))
        let encoded = try JSONEncoder().encode(requirement)
        let decoded = try JSONDecoder().decode(Package.Requirement.self, from: encoded)
        #expect(decoded == requirement)
    }

    @Test
    func `Package.Requirement.range round-trips through JSON`() throws {
        let requirement: Package.Requirement = Version.Semantic(major: 602, minor: 0, patch: 0)..<Version.Semantic(major: 603, minor: 0, patch: 0)
        let encoded = try JSONEncoder().encode(requirement)
        let decoded = try JSONDecoder().decode(Package.Requirement.self, from: encoded)
        #expect(decoded == requirement)
    }

    @Test
    func `Package.Requirement.exact round-trips through JSON`() throws {
        let requirement: Package.Requirement = .exact(Version.Semantic(major: 1, minor: 0, patch: 0))
        let encoded = try JSONEncoder().encode(requirement)
        let decoded = try JSONDecoder().decode(Package.Requirement.self, from: encoded)
        #expect(decoded == requirement)
    }

    @Test
    func `Package.Requirement.branch round-trips through JSON`() throws {
        let requirement = Package.Requirement.branch("main")
        let encoded = try JSONEncoder().encode(requirement)
        let decoded = try JSONDecoder().decode(Package.Requirement.self, from: encoded)
        #expect(decoded == requirement)
    }

    @Test
    func `Package.Requirement.revision round-trips through JSON`() throws {
        let requirement = Package.Requirement.revision(try Git.Object.ID("abc1230000000000000000000000000000000000"))
        let encoded = try JSONEncoder().encode(requirement)
        let decoded = try JSONDecoder().decode(Package.Requirement.self, from: encoded)
        #expect(decoded == requirement)
    }

    @Test
    func `Package.Dependency path-form round-trips through JSON`() throws {
        let dependency = Package.Dependency(
            source: .path("../../swift-molecules/swift-package"),
            name: "swift-package",
            products: ["Package"]
        )
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(Package.Dependency.self, from: encoded)
        #expect(decoded == dependency)
    }

    @Test
    func `Package.Dependency url-form with from round-trips through JSON`() throws {
        let dependency = Package.Dependency(
            source: .url(
                try URI("https://github.com/apple/swift-argument-parser.git"),
                from: Version.Semantic(major: 1, minor: 5, patch: 0)
            ),
            name: "swift-argument-parser",
            products: ["ArgumentParser"]
        )
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(Package.Dependency.self, from: encoded)
        #expect(decoded == dependency)
    }

    @Test
    func `Package.Dependency registry-form round-trips through JSON`() throws {
        let dependency = Package.Dependency(
            source: .registry(
                try Package.Registry.Identifier("apple.swift-argument-parser"),
                from: Version.Semantic(major: 1, minor: 5, patch: 0)
            ),
            name: "swift-argument-parser",
            products: ["ArgumentParser"]
        )
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(Package.Dependency.self, from: encoded)
        #expect(decoded == dependency)
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Package.Dependency.Source path carries SwiftPM path string`() {
        let source = Package.Dependency.Source.path("/tmp/swift-foo")
        switch source {
        case .path(let path):
            #expect(path == "/tmp/swift-foo")

        default:
            Issue.record("expected .path case")
        }
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Package.Dependency with traits round-trips through JSON`() throws {
        let dependency = Package.Dependency(
            source: .path("../lint"),
            name: "lint",
            products: ["Linter"],
            traits: ["Runner"]
        )
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(Package.Dependency.self, from: encoded)
        #expect(decoded == dependency)
        #expect(decoded.traits == ["Runner"])
    }
}
