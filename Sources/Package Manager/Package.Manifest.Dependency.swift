extension Package.Manifest {

    @frozen public enum Dependency {}
}

extension Package.Manifest.Dependency {

    @available(*, deprecated, renamed: "Package.Manifest.Dependency.Repository")
    public typealias SourceControl = Package.Manifest.Dependency.Repository
}
