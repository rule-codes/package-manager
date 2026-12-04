#if !hasFeature(Embedded)
    extension Package.Manifest.Target {

        /// A target dependency as `dump-package` writes it: the dependency, followed in the same
        /// array by its condition (`product: [name, package, moduleAliases, condition]`,
        /// `target: [name, condition]`, `byName: [name, condition]`).
        internal struct _DependencyWire {
            let dependency: Package.Manifest.Target.Dependency
            let condition: Package.Manifest.Condition?

            init(dependency: Package.Manifest.Target.Dependency, condition: Package.Manifest.Condition?) {
                self.dependency = dependency
                self.condition = condition
            }
        }
    }

    extension Package.Manifest.Target._DependencyWire: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case product
            case target
            case byName
        }

        /// Any JSON value in a position the wire does not model (`moduleAliases`).
        private struct _Skipped: Decodable {
            init(from decoder: any Decoder) throws {}
        }

        init(from decoder: any Decoder) throws {
            self.dependency = try Package.Manifest.Target.Dependency(from: decoder)
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let key: CodingKeys
            let leading: Swift::Int
            switch self.dependency {
            case .product: (key, leading) = (.product, 3)
            case .target: (key, leading) = (.target, 1)
            case .byName: (key, leading) = (.byName, 1)
            }
            var arm = try container.nestedUnkeyedContainer(forKey: key)
            for _ in 0..<leading where !arm.isAtEnd {
                _ = try arm.decodeIfPresent(_Skipped.self)
            }
            self.condition = arm.isAtEnd ? nil : try arm.decodeIfPresent(Package.Manifest.Condition.self)
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            var arm: any UnkeyedEncodingContainer
            switch self.dependency {
            case .product(let name, let package):
                arm = container.nestedUnkeyedContainer(forKey: .product)
                try arm.encode(name.underlying)
                try arm.encode(package.underlying)
                try arm.encodeNil()

            case .target(let name):
                arm = container.nestedUnkeyedContainer(forKey: .target)
                try arm.encode(name.underlying)

            case .byName(let name):
                arm = container.nestedUnkeyedContainer(forKey: .byName)
                try arm.encode(name)
            }
            if let condition = self.condition {
                try arm.encode(condition)
            } else {
                try arm.encodeNil()
            }
        }
    }
#endif
