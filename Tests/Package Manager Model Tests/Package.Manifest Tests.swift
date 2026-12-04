import RFC_3986_Standard_Library_Integration
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Package.Manifest stores name, toolsVersion, dependencies`() throws {
        let manifest = Package.Manifest(
            name: "swift-foo",
            toolsVersion: Version.Tools(major: 6, minor: 3),
            dependencies: [
                Package.Dependency(
                    source: .path("../swift-bar"),
                    name: "swift-bar",
                    products: ["Bar"]
                )
            ]
        )
        #expect(manifest.name == "swift-foo")
        #expect(manifest.toolsVersion == (Version.Tools(major: 6, minor: 3)))
        #expect(manifest.dependencies.count == 1)
        #expect(manifest.dependencies[0].name == "swift-bar")
    }

    @Test
    func `Package.Manifest accepts empty dependencies by default`() throws {
        let manifest = Package.Manifest(
            name: "swift-leaf",
            toolsVersion: Version.Tools(major: 6, minor: 3)
        )
        #expect(manifest.dependencies.isEmpty)
    }

    @Test
    func `Package.Manifest equality reflects all fields`() throws {
        let toolsVersion = Version.Tools(major: 6, minor: 3)
        let a = Package.Manifest(name: "swift-foo", toolsVersion: toolsVersion)
        let b = Package.Manifest(name: "swift-foo", toolsVersion: toolsVersion)
        let c = Package.Manifest(name: "swift-bar", toolsVersion: toolsVersion)
        #expect(a == b)
        #expect(a != c)
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Package.Manifest.Target.Dependency.product carries name and package`() {
        let dependency: Package.Manifest.Target.Dependency = .product(name: "Bar", package: "swift-bar")
        guard case .product(let name, let package) = dependency else {
            Issue.record("expected .product case")
            return
        }
        #expect(name == "Bar")
        #expect(package == "swift-bar")
    }

    @Test
    func `Package.Manifest.Target.Dependency.target carries name`() {
        let dependency: Package.Manifest.Target.Dependency = .target(name: "OtherTarget")
        guard case .target(let name) = dependency else {
            Issue.record("expected .target case")
            return
        }
        #expect(name == "OtherTarget")
    }

    @Test
    func `Package.Manifest.Target.Dependency.byName carries literal string`() {
        let dependency: Package.Manifest.Target.Dependency = .byName("LooseLiteralForm")
        guard case .byName(let literal) = dependency else {
            Issue.record("expected .byName case")
            return
        }
        #expect(literal == "LooseLiteralForm")
    }

    @Test
    func `Package.Manifest.Target.Dependency cases differ via equality`() {
        let viaProduct: Package.Manifest.Target.Dependency = .product(name: "Foo", package: "swift-foo")
        let viaTarget: Package.Manifest.Target.Dependency = .target(name: "Foo")
        let viaByName: Package.Manifest.Target.Dependency = .byName("Foo")
        #expect(viaProduct != viaTarget)
        #expect(viaTarget != viaByName)
        #expect(viaProduct != viaByName)
    }
}
