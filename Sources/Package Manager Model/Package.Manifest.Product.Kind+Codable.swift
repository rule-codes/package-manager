#if !hasFeature(Embedded)
    extension Package.Manifest.Product.Kind: Codable {
        private enum CodingKeys: Swift::String, CodingKey {
            case library
            case executable
            case plugin
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            if container.contains(.library) {
                let raws = try container.decode([Swift::String].self, forKey: .library)
                guard let first = raws.first else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .library,
                        in: container,
                        debugDescription: "expected single-element [String] for library link kind"
                    )
                }
                guard let linkage = Package.Manifest.Product.Linkage(rawValue: first) else {
                    throw DecodingError.dataCorruptedError(
                        forKey: .library,
                        in: container,
                        debugDescription: "unknown library link kind '\(first)'"
                    )
                }
                self = .library(linkage)
                return
            }
            if container.contains(.executable) {
                self = .executable
                return
            }
            if container.contains(.plugin) {
                self = .plugin
                return
            }
            throw Package.Manifest.Evaluation._corrupt("Product kind matched none of library/executable/plugin", at: container.codingPath)
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            let key: CodingKeys
            switch self {
            case .library(let linkage):
                return try container.encode([linkage], forKey: .library)

            case .executable:
                key = .executable

            case .plugin:
                key = .plugin
            }
            try container.encodeNil(forKey: key)
        }
    }
#endif
