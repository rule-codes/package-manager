#if !hasFeature(Embedded)
    import Path

    extension Package.Manifest.Target: Codable {
        private enum CodingKeys: Swift::String, CodingKey {
            case name
            case type
            case dependencies
            case path
            case exclude
            case sources
            case settings
        }

        private struct _SettingWire: Codable {
            let condition: Package.Manifest.Condition?
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let nameString = try container.decode(Swift::String.self, forKey: .name)
            let kindRaw = try container.decode(Swift::String.self, forKey: .type)
            guard let kind = Package.Manifest.Target.Kind(rawValue: kindRaw) else {
                throw DecodingError.dataCorruptedError(
                    forKey: .type,
                    in: container,
                    debugDescription: "unknown target type '\(kindRaw)'"
                )
            }
            let wires =
                try container.value(.dependencies) as [_DependencyWire]? ?? []
            var conditions: [Package.Manifest.Target.Dependency: Package.Manifest.Condition] = [:]
            for wire in wires {
                conditions[wire.dependency] = wire.condition
            }
            let path = try container.value(.path) as Path::Path?
            let exclude = try container.value(.exclude) as [Swift::String]? ?? []
            let sources = try container.value(.sources) as [Swift::String]?
            let settings = try container.value(.settings) as [_SettingWire]? ?? []
            self.init(
                name: Package.Target.Name(_unchecked: nameString),
                kind: kind,
                dependencies: wires.map(\.dependency),
                path: path,
                exclude: exclude,
                sources: sources,
                conditions: conditions,
                settings: settings.compactMap(\.condition)
            )
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(self.name.underlying, forKey: .name)

            try container.encode(self.kind.rawValue, forKey: .type)
            try container.encode(
                self.dependencies.map { _DependencyWire(dependency: $0, condition: self.conditions[$0]) },
                forKey: .dependencies
            )
            if let path { try container.encode(path, forKey: .path) }
            if !self.exclude.isEmpty { try container.encode(self.exclude, forKey: .exclude) }
            if let sources { try container.encode(sources, forKey: .sources) }
            if !self.settings.isEmpty {
                try container.encode(self.settings.map { _SettingWire(condition: $0) }, forKey: .settings)
            }
        }
    }
#endif
