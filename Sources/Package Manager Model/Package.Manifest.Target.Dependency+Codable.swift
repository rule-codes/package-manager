#if !hasFeature(Embedded)
    extension Package.Manifest.Target.Dependency: Codable {

        public init(from decoder: any Decoder) throws {
            self = try Package.Manifest.Target._DependencyWire.dependency(from: decoder).dependency
        }

        public func encode(to encoder: any Encoder) throws {
            try Package.Manifest.Target._DependencyWire(dependency: self, condition: nil).encode(to: encoder)
        }
    }
#endif
