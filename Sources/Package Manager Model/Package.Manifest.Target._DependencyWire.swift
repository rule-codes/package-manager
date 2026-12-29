#if !hasFeature(Embedded)
    extension Package.Manifest.Target {

        internal struct _DependencyWire {
            let dependency: Package.Manifest.Target.Dependency
            let condition: Package.Manifest.Condition?
        }
    }

    extension Package.Manifest.Target._DependencyWire: Codable {

        private enum CodingKeys: Swift::String, CodingKey {
            case product
            case target
            case byName
        }

        private struct _Skipped: Decodable {
            init(from decoder: any Decoder) throws {}
        }

        init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            let key: CodingKeys
            if container.contains(.product) {
                key = .product
            } else if container.contains(.target) {
                key = .target
            } else if container.contains(.byName) {
                key = .byName
            } else {
                throw Package.Manifest.Evaluation._corrupt(
                    "Target dependency matched none of product/target/byName",
                    at: container.codingPath
                )
            }
            var arm = try container.nestedUnkeyedContainer(forKey: key)
            let name = try arm.decode(Swift::String.self)
            let dependency: Package.Manifest.Target.Dependency =
                switch key {
                case .product:
                    .product(
                        name: Package.Product.Name(_unchecked: name),
                        package: Package.Name(_unchecked: try arm.decode(Swift::String.self))
                    )

                case .target: .target(name: Package.Target.Name(_unchecked: name))
                case .byName: .byName(name)
                }
            if case .product = dependency, !arm.isAtEnd {
                _ = try arm.decodeIfPresent(_Skipped.self)
            }
            self.init(
                dependency: dependency,
                condition: arm.isAtEnd ? nil : try arm.decodeIfPresent(Package.Manifest.Condition.self)
            )
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            let key: CodingKeys =
                switch self.dependency {
                case .product: .product
                case .target: .target
                case .byName: .byName
                }
            var arm = container.nestedUnkeyedContainer(forKey: key)
            switch self.dependency {
            case .product(let name, let package):
                try arm.encode(name.underlying)
                try arm.encode(package.underlying)
                try arm.encodeNil()

            case .target(let name):
                try arm.encode(name.underlying)

            case .byName(let name):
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
