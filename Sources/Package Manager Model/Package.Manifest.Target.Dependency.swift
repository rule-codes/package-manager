extension Package.Manifest.Target {

    @frozen public enum Dependency: Swift::Sendable, Swift::Hashable {

        case product(name: Package.Product.Name, package: Package.Name)

        case target(name: Package.Target.Name)

        case byName(Swift::String)
    }
}
