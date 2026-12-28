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
            tokens = try Package.Dependency.Declaration.Parser().tokenize(
                Swift::String(decoding: source.map(\.underlying), as: Swift::UTF8.self)
            )
        } catch {
            return false
        }
        var rest = Swift::ArraySlice(tokens)
        while let token = rest.popFirst() {
            switch token.kind {
            case .identifier("import"):
                if rest.first?.kind == .identifier("PackageDescription") { return true }

            case .identifier("let"), .identifier("var"):
                guard rest.first?.kind == .identifier("package") else { continue }
                let value = rest.dropFirst()
                let isManifest = zip(value.prefix(3), value.dropFirst()).contains { name, next in
                    name.kind == .identifier("Package") && next.kind == .punctuation(0x28)
                }
                if isManifest { return true }

            default:
                continue
            }
        }
        return false
    }
}
