#if SwiftSyntax
    internal import SwiftParser
    public import SwiftSyntax

    extension Package.Manifest {

        // UNFROZEN: a reading still being designed, which gains fields.
        public struct Call {
            public let syntax: FunctionCallExprSyntax

            public init(_ syntax: FunctionCallExprSyntax) {
                self.syntax = syntax
            }
        }
    }

    extension Package.Manifest.Call {

        public init?(_ expression: ExprSyntax) {
            guard let syntax = expression.as(FunctionCallExprSyntax.self) else { return nil }
            self.init(syntax)
        }

        public static func all(in tree: some SyntaxProtocol) -> [Self] {
            let visitor = Visitor(viewMode: .sourceAccurate)
            visitor.walk(tree)
            return visitor.found
        }

        private final class Visitor: SyntaxVisitor {
            var found: [Package.Manifest.Call] = []

            override func visit(_ node: FunctionCallExprSyntax) -> SyntaxVisitorContinueKind {
                found.append(.init(node))
                return .visitChildren
            }
        }
    }

    extension Package.Manifest.Call {

        public var isPackage: Swift::Bool {
            syntax.calledExpression.as(DeclReferenceExprSyntax.self)?.baseName.text == "Package"
        }

        public var factory: Swift::String? {
            syntax.calledExpression.as(MemberAccessExprSyntax.self)?.declName.baseName.text
        }

        public var implicitFactory: Swift::String? {
            guard let member = syntax.calledExpression.as(MemberAccessExprSyntax.self), member.base == nil else { return nil }
            return member.declName.baseName.text
        }

        public func argument(_ label: Swift::String) -> ExprSyntax? {
            syntax.arguments.first { $0.label?.text == label }?.expression
        }

        public func elements(_ label: Swift::String) -> [ExprSyntax]? {
            argument(label)?.as(ArrayExprSyntax.self)?.elements.map(\.expression)
        }

        public func text(_ label: Swift::String) -> Swift::String? {
            argument(label).flatMap(Self.text)
        }

        public static func text(_ expression: ExprSyntax) -> Swift::String? {
            expression.as(StringLiteralExprSyntax.self)?.representedLiteralValue
        }

        public var address: Package.Manifest.Declaration.Dependency.Address? { address(Self.text) }

        func address(_ text: (ExprSyntax) -> Swift::String?) -> Package.Manifest.Declaration.Dependency.Address? {
            for argument in syntax.arguments {
                guard let label = argument.label?.text, ["url", "path", "id"].contains(label) else { continue }
                return text(argument.expression).flatMap { .init(label, $0) }
            }
            return nil
        }

        public var isDependency: Swift::Bool {
            var current = syntax.parent
            while let candidate = current {
                if candidate.as(LabeledExprSyntax.self)?.label?.text == "dependencies" { return true }
                if let type = candidate.as(PatternBindingSyntax.self)?.typeAnnotation?.type {
                    let element = type.as(ArrayTypeSyntax.self)?.element ?? type
                    if Package.Manifest.Reader.dependency.contains(element.trimmedDescription) { return true }
                }
                if let declaration = candidate.as(ExtensionDeclSyntax.self) {
                    return Package.Manifest.Reader.dependency.contains(declaration.extendedType.trimmedDescription)
                }
                current = candidate.parent
            }
            return false
        }
    }
#endif
