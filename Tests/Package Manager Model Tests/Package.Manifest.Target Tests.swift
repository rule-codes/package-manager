import Foundation
import Path
import RFC_3986_Standard_Library_Integration
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Codable Round-Trip` {
    @Test
    func `Manifest.Target regular round-trips through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "SPM Standard",
            kind: .regular,
            dependencies: [
                .product(name: "Package", package: "swift-package"),
                .target(name: "Helpers"),
                .byName("LooseLiteral"),
            ],
            path: nil
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
    }

    @Test
    func `Manifest.Target dependency conditions round-trip through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "SPM Standard",
            kind: .regular,
            dependencies: [
                .product(name: "Package", package: "swift-package"),
                .target(name: "Helpers"),
                .byName("LooseLiteral"),
            ],
            path: nil,
            conditions: [
                .product(name: "Package", package: "swift-package"): .init(traits: ["Package"]),
                .byName("LooseLiteral"): .init(platforms: ["linux"]),
            ]
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
    }

    @Test
    func `Manifest.Target executable round-trips through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "Linter CLI",
            kind: .executable,
            dependencies: [.target(name: "Linter")]
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
    }

    @Test
    func `Manifest.Target test round-trips through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "Foo Tests",
            kind: .test,
            dependencies: [.byName("Foo")]
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
    }

    @Test
    func `Manifest.Target macro round-trips through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "MyMacro",
            kind: .macro,
            dependencies: []
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
    }

    @Test
    func `Manifest.Target with custom path round-trips through JSON`() throws {
        let target = Package.Manifest.Target(
            name: "Custom",
            kind: .regular,
            dependencies: [],
            path: try Path::Path(validating: "Sources/Custom/Override")
        )
        let encoded = try JSONEncoder().encode(target)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: encoded
        )
        #expect(decoded == target)
        #expect(decoded.path?.string == "Sources/Custom/Override")
    }

    @Test
    func `Manifest.Target decodes dump-package wire shape ignoring extras`() throws {
        let json = """
            {
              "dependencies": [
                {"product": ["Package", "swift-package", null, null]},
                {"target": ["SiblingTarget", null]},
                {"byName": ["LooseLiteral", null]}
              ],
              "exclude": [],
              "name": "SPM Standard",
              "packageAccess": true,
              "resources": [],
              "settings": [],
              "type": "regular"
            }
            """
        let data = try #require(json.data(using: .utf8))
        let target = try JSONDecoder().decode(
            Package.Manifest.Target.self,
            from: data
        )
        #expect(target.name == "SPM Standard")
        #expect(target.kind == .regular)
        #expect(target.dependencies.count == 3)

        guard case .product(let pName, let pkgName) = target.dependencies[0] else {
            Issue.record("expected .product dependency")
            return
        }
        #expect(pName == "Package")
        #expect(pkgName == "swift-package")

        guard case .target(let tName) = target.dependencies[1] else {
            Issue.record("expected .target dependency")
            return
        }
        #expect(tName == "SiblingTarget")

        guard case .byName(let name) = target.dependencies[2] else {
            Issue.record("expected .byName dependency")
            return
        }
        #expect(name == "LooseLiteral")
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Codable Round-Trip` {
    @Test
    func `Package.Manifest.Target.Dependency.product round-trips through JSON`() throws {
        let dependency: Package.Manifest.Target.Dependency = .product(
            name: "ArgumentParser",
            package: "swift-argument-parser"
        )
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.Dependency.self,
            from: encoded
        )
        #expect(decoded == dependency)
    }

    @Test
    func `Package.Manifest.Target.Dependency.target round-trips through JSON`() throws {
        let dependency: Package.Manifest.Target.Dependency = .target(name: "SiblingTarget")
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.Dependency.self,
            from: encoded
        )
        #expect(decoded == dependency)
    }

    @Test
    func `Package.Manifest.Target.Dependency.byName round-trips through JSON`() throws {
        let dependency: Package.Manifest.Target.Dependency = .byName("Foo")
        let encoded = try JSONEncoder().encode(dependency)
        let decoded = try JSONDecoder().decode(
            Package.Manifest.Target.Dependency.self,
            from: encoded
        )
        #expect(decoded == dependency)
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Package.Manifest.Target.Kind has all seven SwiftPM kinds`() {

        #expect(Package.Manifest.Target.Kind.allCases.count == 7)
        #expect(Package.Manifest.Target.Kind.allCases.contains(.regular))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.executable))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.test))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.plugin))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.binary))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.system))
        #expect(Package.Manifest.Target.Kind.allCases.contains(.macro))
    }

    @Test
    func `Package.Manifest.Product.Linkage has three SwiftPM link kinds`() {
        #expect(Package.Manifest.Product.Linkage.allCases.count == 3)
        #expect(Package.Manifest.Product.Linkage.static.rawValue == "static")
        #expect(Package.Manifest.Product.Linkage.dynamic.rawValue == "dynamic")
        #expect(Package.Manifest.Product.Linkage.automatic.rawValue == "automatic")
    }
}
