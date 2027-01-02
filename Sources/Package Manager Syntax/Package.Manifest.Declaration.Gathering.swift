#if SwiftSyntax
    internal import Path
    internal import SwiftSyntax

    extension Package.Manifest.Declaration {
        struct Gathering {
            private(set) var declaration = Package.Manifest.Declaration()
            private let reader: Package.Manifest.Reader

            init(of file: SourceFileSyntax) {
                reader = Package.Manifest.Reader(of: file)
            }
        }
    }

    extension Package.Manifest.Declaration.Gathering {
        private typealias Declaration = Package.Manifest.Declaration

        mutating func read(_ call: Package.Manifest.Call) {
            if call.isPackage { package(call) }
            switch call.implicitFactory {
            case "package": dependency(call)

            case "plugin":
                if let package = call.argument("package").flatMap(reader.text) { declaration.pluginPackages.insert(package.lowercased()) }

            default: break
            }
            guard let factory = call.factory, !call.isDependency else { return }
            switch factory {
            case "plugin" where call.argument("capability") == nil: break

            case "library":
                if let product = product(call) { declaration.products.append(product) }

            case "executable":
                if let product = product(call) { declaration.executables.append(product) }

            default:
                if let kind = Self.kinds[factory] { target(call, kind: kind) }
            }
        }

        private static let kinds: [Swift::String: Package.Manifest.Target.Kind] = [
            "target": .regular, "macro": .macro, "executableTarget": .executable, "testTarget": .test,
            "systemLibrary": .system, "binaryTarget": .binary, "plugin": .plugin,
        ]

        private mutating func resolved(_ expression: ExprSyntax) -> Swift::String? {
            reader.text(expression, unhandled: &declaration.unhandledSourceShape)
        }

        private mutating func unhandled(_ shape: Swift::String) {
            declaration.unhandledSourceShape = declaration.unhandledSourceShape ?? shape
        }

        private mutating func package(_ call: Package.Manifest.Call) {
            if let name = call.argument("name") {
                declaration.name = resolved(name)
                declaration.position = name.positionAfterSkippingLeadingTrivia
            }
            guard let traits = call.elements("traits") else { return }
            declaration.traits = traits.compactMap(reader.trait)
            for element in traits {
                guard let call = Package.Manifest.Call(element), let factory = call.factory, let enabled = call.elements("enabledTraits") else { continue }
                let names = enabled.compactMap(reader.text)
                if factory == "default" {
                    declaration.defaults = names
                } else if let name = reader.trait(element) {
                    declaration.enabled[name] = names
                }
            }
        }

        private mutating func product(_ call: Package.Manifest.Call) -> Declaration.Product? {
            guard let stated = call.argument("name"), let name = resolved(stated), let targets = call.argument("targets") else { return nil }
            guard let elements = call.elements("targets") else {
                unhandled("computed product targets '\(targets.trimmedDescription)'")
                return nil
            }
            var members: [Swift::String] = []
            for element in elements {
                if let member = resolved(element) { members.append(member) }
            }
            return .init(
                name: name,
                targets: members,
                position: stated.positionAfterSkippingLeadingTrivia,
                dynamic: call.argument("type")?.as(MemberAccessExprSyntax.self)?.declName.baseName.text == "dynamic"
            )
        }

        private mutating func target(_ call: Package.Manifest.Call, kind: Package.Manifest.Target.Kind) {
            guard let stated = call.argument("name"), let name = resolved(stated) else { return }
            let shape = declaration.unhandledSourceShape
            var edges: [Declaration.Edge] = []
            if let elements = call.elements("dependencies") {
                for element in elements { edges += self.edges(element, visited: []) }
            } else if let dependencies = call.argument("dependencies") {
                unhandled("computed target dependencies '\(dependencies.trimmedDescription)'")
            }
            if kind == .test { declaration.unhandledSourceShape = shape }
            declaration.targets.append(
                .init(
                    name: name,
                    kind: kind,
                    path: call.text("path").flatMap { Path::Path(checking: $0) },
                    position: stated.positionAfterSkippingLeadingTrivia,
                    edges: edges,
                    excluded: (call.elements("exclude") ?? []).compactMap(reader.text),
                    copied: (call.elements("resources") ?? []).compactMap(copied),
                    c: kind == .system || ["publicHeadersPath", "cSettings", "cxxSettings"].contains { call.argument($0) != nil }
                )
            )
        }

        private func copied(_ resource: ExprSyntax) -> Swift::String? {
            guard let call = Package.Manifest.Call(resource), ["copy", "embedInCode"].contains(call.factory) else { return nil }
            return call.syntax.arguments.first.flatMap { reader.text($0.expression) }
        }

        private mutating func dependency(_ call: Package.Manifest.Call) {
            guard let address = reader.address(of: call) else { return }
            declaration.dependencies.append(
                .init(
                    address: address,
                    name: call.argument("name").flatMap(reader.text)?.lowercased(),
                    traits: call.argument("traits") != nil,
                    requested: Swift::Set((call.elements("traits") ?? []).compactMap(reader.trait)),
                    position: call.syntax.positionAfterSkippingLeadingTrivia
                )
            )
        }

        private mutating func edges(_ expression: ExprSyntax, visited: Swift::Set<Swift::String>) -> [Declaration.Edge] {
            let position = expression.positionAfterSkippingLeadingTrivia
            if expression.is(StringLiteralExprSyntax.self) {
                guard let text = Package.Manifest.Call.text(expression) else {
                    unhandled("interpolated target dependency '\(expression.trimmedDescription)'")
                    return []
                }
                return [.init(reference: .target(text), traits: [], position: position)]
            }
            if let call = Package.Manifest.Call(expression) {
                let traits = conditionTraits(call)
                switch call.factory {
                case "target", "byName":
                    let stated = call.syntax.arguments.first { $0.label?.text == "name" || $0.label == nil }
                    guard let stated, let name = resolved(stated.expression) else { return [] }
                    return [.init(reference: .target(name), traits: traits, position: position)]

                case "product":
                    guard let stated = call.argument("name"), let name = resolved(stated) else { return [] }
                    let package = call.argument("package").flatMap { resolved($0) } ?? name
                    return [.init(reference: .product(name, package: package), traits: traits, position: position)]

                default: break
                }
            }
            if let member = expression.as(MemberAccessExprSyntax.self), member.base == nil {
                let name = member.declName.baseName.text
                guard !visited.contains(name), let body = reader.dependencies[name] else {
                    unhandled("unresolved target dependency accessor '\(name)'")
                    return []
                }
                return edges(body, visited: visited.union([name]))
            }
            unhandled("unhandled target dependency '\(expression.trimmedDescription)'")
            return []
        }

        private func conditionTraits(_ call: Package.Manifest.Call) -> [Swift::String] {
            guard let condition = call.argument("condition").flatMap(Package.Manifest.Call.init), condition.factory == "when" else { return [] }
            return (condition.elements("traits") ?? []).compactMap(reader.text)
        }
    }
#endif
