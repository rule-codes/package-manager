#if SwiftSyntax
    internal import SwiftParser
    public import SwiftSyntax

    extension Package.Manifest {

        // UNFROZEN: a reading still being designed, which gains fields.
        public struct Reader {
            private let constants: [Swift::String: ExprSyntax]
            private let suffixes: [Swift::String: ExprSyntax]
            public let dependencies: [Swift::String: ExprSyntax]

            public init(of file: SourceFileSyntax) {
                let strings: Swift::Set<Swift::String> = ["String", "Swift.String", "Swift::String"]
                constants = Self.accessors(in: file, of: strings, static: true)
                suffixes = Self.accessors(in: file, of: strings, static: false)
                dependencies = Self.accessors(in: file, of: Self.dependency, static: true)
            }
        }
    }

    extension Package.Manifest.Reader {
        static let dependency: Swift::Set<Swift::String> = ["Target.Dependency", "PackageDescription.Target.Dependency"]

        private static func accessors(
            in file: SourceFileSyntax,
            of types: Swift::Set<Swift::String>,
            static isStatic: Swift::Bool
        ) -> [Swift::String: ExprSyntax] {
            var bodies: [Swift::String: ExprSyntax] = [:]
            for statement in statements(file.statements) {
                guard let declaration = statement.item.as(ExtensionDeclSyntax.self), types.contains(declaration.extendedType.trimmedDescription)
                else { continue }
                for member in declaration.memberBlock.members {
                    guard let variable = member.decl.as(VariableDeclSyntax.self),
                        variable.modifiers.contains(where: { $0.name.tokenKind == .keyword(.static) }) == isStatic
                    else { continue }
                    for binding in variable.bindings {
                        guard let pattern = binding.pattern.as(IdentifierPatternSyntax.self), let body = body(of: binding) else { continue }
                        bodies[pattern.identifier.text] = body
                    }
                }
            }
            return bodies
        }

        private static func statements(_ list: CodeBlockItemListSyntax) -> [CodeBlockItemSyntax] {
            list.flatMap { item -> [CodeBlockItemSyntax] in
                guard case .decl(let declaration) = item.item, let condition = declaration.as(IfConfigDeclSyntax.self) else { return [item] }
                return condition.clauses.compactMap { $0.elements?.as(CodeBlockItemListSyntax.self) }.flatMap(statements)
            }
        }

        private static func body(of binding: PatternBindingSyntax) -> ExprSyntax? {
            if let initializer = binding.initializer?.value { return initializer }
            guard case .getter(let items) = binding.accessorBlock?.accessors, items.count == 1 else { return nil }
            return items.first?.item.as(ExprSyntax.self)
        }
    }

    extension Package.Manifest.Reader {
        public func text(_ expression: ExprSyntax) -> Swift::String? {
            var ignored: Swift::String?
            return text(expression, unhandled: &ignored)
        }

        public func text(_ expression: ExprSyntax, unhandled: inout Swift::String?) -> Swift::String? {
            text(expression, of: nil, visited: [], unhandled: &unhandled)
        }

        public func trait(_ expression: ExprSyntax) -> Swift::String? {
            if expression.is(StringLiteralExprSyntax.self) { return text(expression) }
            guard let call = Package.Manifest.Call(expression), call.factory == "trait" else { return nil }
            return call.argument("name").flatMap(text)
        }

        public func address(of call: Package.Manifest.Call) -> Package.Manifest.Declaration.Dependency.Address? { call.address(text) }

        public func dependency(_ expression: ExprSyntax) -> ExprSyntax {
            var visited: Swift::Set<Swift::String> = []
            var current = expression
            while let member = current.as(MemberAccessExprSyntax.self), member.base == nil,
                visited.insert(member.declName.baseName.text).inserted,
                let body = dependencies[member.declName.baseName.text]
            {
                current = body
            }
            return current
        }

        private func text(
            _ expression: ExprSyntax,
            of receiver: Swift::String?,
            visited: Swift::Set<Swift::String>,
            unhandled: inout Swift::String?
        ) -> Swift::String? {
            if let literal = expression.as(StringLiteralExprSyntax.self) { return literal.representedLiteralValue }
            if let receiver, expression.as(DeclReferenceExprSyntax.self)?.baseName.text == "self" { return receiver }

            if let member = expression.as(MemberAccessExprSyntax.self) {
                let name = member.declName.baseName.text
                var receiver = receiver
                if let base = member.base {
                    guard let text = text(base, of: receiver, visited: visited, unhandled: &unhandled) else { return nil }
                    receiver = text
                }
                let key = (member.base == nil ? "static:" : "instance:") + name
                guard !visited.contains(key), let body = (member.base == nil ? constants : suffixes)[name] else {
                    unhandled = unhandled ?? "unresolved manifest string accessor '\(name)'"
                    return nil
                }
                return text(body, of: receiver, visited: visited.union([key]), unhandled: &unhandled)
            }

            guard let operands = Self.sum(expression) else {
                unhandled = unhandled ?? "unsupported manifest string expression '\(expression.trimmedDescription)'"
                return nil
            }
            var sum = ""
            for operand in operands {
                guard let part = text(operand, of: receiver, visited: visited, unhandled: &unhandled) else { return nil }
                sum += part
            }
            return sum
        }

        private static func sum(_ expression: ExprSyntax) -> [ExprSyntax]? {
            func isPlus(_ expression: ExprSyntax) -> Swift::Bool { expression.as(BinaryOperatorExprSyntax.self)?.operator.text == "+" }
            if let infix = expression.as(InfixOperatorExprSyntax.self) {
                return isPlus(infix.operator) ? [infix.leftOperand, infix.rightOperand] : nil
            }
            guard let elements = expression.as(SequenceExprSyntax.self)?.elements.enumerated() else { return nil }
            guard elements.allSatisfy({ $0.offset.isMultiple(of: 2) || isPlus($0.element) }) else { return nil }
            return elements.filter { $0.offset.isMultiple(of: 2) }.map(\.element)
        }
    }
#endif
