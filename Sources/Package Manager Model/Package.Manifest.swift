public import Byte

extension Package {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    public struct Manifest: Swift::Sendable, Swift::Hashable {

        public let name: Package.Name

        public let toolsVersion: Version.Tools

        public let dependencies: [Package.Dependency]

        public let products: [Manifest.Product]

        public let targets: [Manifest.Target]

        public let platforms: [Package.Platform.Deployment]?

        public init(
            name: Package.Name,
            toolsVersion: Version.Tools,
            dependencies: [Package.Dependency] = [],
            products: [Manifest.Product] = [],
            targets: [Manifest.Target] = [],
            platforms: [Package.Platform.Deployment]? = nil
        ) {
            self.name = name
            self.toolsVersion = toolsVersion
            self.dependencies = dependencies
            self.products = products
            self.targets = targets
            self.platforms = platforms
        }
    }
}

extension Package.Manifest {
    public static func recognizes(_ source: [Byte]) -> Swift::Bool {
        let tokens: [Package.Dependency.Declaration.Parser.Token]
        do throws(Package.Dependency.Declaration.Parser.Error) {
            tokens = try Package.Dependency.Declaration.Parser().tokenize(source.map(\.underlying))
        } catch {
            return false
        }
        let kinds = tokens.map(\.kind)
        for index in kinds.indices {
            if kinds[index] == .identifier("import"),
                index + 1 < kinds.count,
                kinds[index + 1] == .identifier("PackageDescription")
            {
                return true
            }
            guard kinds[index] == .identifier("let") || kinds[index] == .identifier("var"),
                index + 1 < kinds.count,
                kinds[index + 1] == .identifier("package")
            else { continue }
            let call = kinds.indices.dropFirst(index + 2).prefix(3)
            guard
                call.contains(where: { position in
                    kinds[position] == .identifier("Package")
                        && position + 1 < kinds.count
                        && kinds[position + 1] == .punctuation(0x28)
                })
            else { continue }
            return true
        }
        return false
    }
}
