public import Package_Manager_Model

extension Package.Manager {
    // UNFROZEN: a record still being designed, which gains fields.
    public struct Catalog: Sendable {
        public let manifest: Swift.String
        public let toolchain: Swift.String
        public let evaluation: Package.Manifest.Evaluation

        public init(
            manifest: Swift.String,
            toolchain: Swift.String,
            evaluation: Package.Manifest.Evaluation
        ) {
            self.manifest = manifest
            self.toolchain = toolchain
            self.evaluation = evaluation
        }
    }
}

extension Package.Manager.Catalog: Swift.Equatable {}
extension Package.Manager.Catalog: Swift.Hashable {}
