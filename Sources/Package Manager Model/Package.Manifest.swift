public import Byte
import Product_Macro

extension Package {

    // UNFROZEN: a record of what SwiftPM reports, which gains fields as SwiftPM does.
    @Memberwise
    public struct Manifest: Swift::Sendable, Swift::Hashable {

        public let name: Package.Name

        public let toolsVersion: Version.Tools

        @Default([])
        public let dependencies: [Package.Dependency]

        @Default([])
        public let products: [Manifest.Product]

        @Default([])
        public let targets: [Manifest.Target]

        @Default(nil)
        public let platforms: [Package.Platform.Deployment]?
    }
}

extension Package.Manifest {
    public static func recognizes(_ source: [Byte]) -> Swift::Bool {
        let tokens: [Package.Dependency.Declaration.Parser.Token]
        do throws(Package.Dependency.Declaration.Parser.Error) {
            tokens = try Package.Dependency.Declaration.Parser().tokenize(source.lazy.map(\.underlying))
        } catch {
            return false
        }
        for index in tokens.indices {
            if tokens[index].kind == .identifier("import"),
                index + 1 < tokens.count,
                tokens[index + 1].kind == .identifier("PackageDescription")
            {
                return true
            }
            guard tokens[index].kind == .identifier("let") || tokens[index].kind == .identifier("var"),
                index + 1 < tokens.count,
                tokens[index + 1].kind == .identifier("package")
            else { continue }
            let call = tokens.indices.dropFirst(index + 2).prefix(3)
            guard
                call.contains(where: { position in
                    tokens[position].kind == .identifier("Package")
                        && position + 1 < tokens.count
                        && tokens[position + 1].kind == .punctuation(0x28)
                })
            else { continue }
            return true
        }
        return false
    }
}
