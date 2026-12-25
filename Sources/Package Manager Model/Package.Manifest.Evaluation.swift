import Product_Macro

extension Package.Manifest {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    @Memberwise
    public struct Evaluation: Swift::Sendable, Swift::Hashable {

        public let name: Package.Name

        public let toolsVersion: Version.Tools

        @Default([])
        public let dependencies: [Package.Dependency.Evaluation]

        @Default([])
        public let products: [Package.Manifest.Product]

        @Default([])
        public let targets: [Package.Manifest.Target]

        @Default(nil)
        public let platforms: [Package.Platform.Deployment]?

        @Default([])
        public let traits: [Package.Manifest.Trait]
    }
}
