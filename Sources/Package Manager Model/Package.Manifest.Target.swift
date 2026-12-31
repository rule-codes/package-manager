public import Path
import Product_Macro

extension Package.Manifest {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    @Memberwise
    public struct Target: Swift::Sendable, Swift::Hashable {

        public let name: Package.Target.Name

        public let kind: Kind

        @Default([])
        public let dependencies: [Dependency]

        @Default(nil)
        public let path: Path::Path?

        @Default([])
        public let exclude: [Swift::String]

        @Default(nil)
        public let sources: [Swift::String]?

        @Default([Dependency: Package.Manifest.Condition]())
        public let conditions: [Dependency: Package.Manifest.Condition]

        @Default([])
        public let settings: [Package.Manifest.Condition]
    }
}
