extension Package.Manifest.Target {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Dependency: Swift::Sendable, Swift::Hashable {

        case product(name: Package.Product.Name, package: Package.Name)

        case target(name: Package.Target.Name)

        case byName(Swift::String)
    }
}
