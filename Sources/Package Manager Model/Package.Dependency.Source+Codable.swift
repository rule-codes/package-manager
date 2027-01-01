internal import IETF_RFC_3986
internal import Package_Registry
internal import Path
internal import URI

#if !hasFeature(Embedded)
    extension Package.Dependency.Source: Codable {
        private enum CodingKeys: Swift::String, CodingKey {
            case kind
            case path
            case url
            case identity
            case requirement
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let kind = try container.decode(Kind.self, forKey: .kind)
            switch kind {
            case .path:
                self = .path(try container.decode(Path::Path.self, forKey: .path))

            case .url:
                let urlString = try container.decode(Swift::String.self, forKey: .url)
                let url: URI
                do throws(IETF.RFC.`3986`.Error) {
                    url = try URI(urlString)
                } catch {
                    throw DecodingError.dataCorruptedError(
                        forKey: .url,
                        in: container,
                        debugDescription: "Invalid URI '\(urlString)': \(error)"
                    )
                }
                let requirement = try container.decode(
                    Package.Requirement.self,
                    forKey: .requirement
                )
                self = .url(url, requirement)

            case .registry:
                let identity = try Package.Manifest.Evaluation._registry(
                    container.decode(Swift::String.self, forKey: .identity),
                    at: container.codingPath + [CodingKeys.identity]
                )
                let requirement = try container.decode(
                    Package.Requirement.self,
                    forKey: .requirement
                )
                self = .registry(identity, requirement)
            }
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch self {
            case .path(let path):
                try container.encode(Kind.path, forKey: .kind)
                try container.encode(path, forKey: .path)

            case .url(let url, let requirement):
                try container.encode(Kind.url, forKey: .kind)
                try container.encode(url.value, forKey: .url)
                try container.encode(requirement, forKey: .requirement)

            case .registry(let identity, let requirement):
                try container.encode(Kind.registry, forKey: .kind)
                try container.encode(identity.description, forKey: .identity)
                try container.encode(requirement, forKey: .requirement)
            }
        }
    }
#endif
