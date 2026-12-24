import Package_Manager_Model
import Testing

@Suite struct `Package.Manifest.isFileName Tests` {
    @Test(arguments: ["Package.swift", "Package@swift-6.swift", "Package@swift-6.2.swift"])
    func `manifest file names are recognized`(_ name: Swift::String) {
        #expect(Package.Manifest.isFileName(name))
    }

    @Test(arguments: [
        "Package.resolved", "Package@swift-.swift", "Package@swift-6..swift", "Package@swift-x.swift",
        "Other.swift", "MyPackage.swift",
    ])
    func `other file names are not manifests`(_ name: Swift::String) {
        #expect(!Package.Manifest.isFileName(name))
    }
}
