#if !hasFeature(Embedded)
    extension Package.Manifest.Condition: Codable {
        private enum CodingKeys: Swift::String, CodingKey {
            case platformNames
            case traits
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.init(
                platforms: try container.value(.platformNames) as [Swift::String]? ?? [],
                traits: try container.value(.traits) as Swift::Set<Swift::String>?
            )
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(self.platforms, forKey: .platformNames)
            if let traits { try container.encode(traits.sorted(), forKey: .traits) }
        }
    }
#endif
