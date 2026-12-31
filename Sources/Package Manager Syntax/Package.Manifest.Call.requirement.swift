#if SwiftSyntax
    internal import Git
    public import SwiftSyntax

    extension Package.Manifest.Call {

        public var requirement: (argument: LabeledExprSyntax, value: Package.Requirement?)? {
            guard argument("path") == nil,
                let argument = syntax.arguments.first(where: { !["url", "id", "name", "traits"].contains($0.label?.text) })
            else { return nil }
            return (argument, Self.requirement(argument))
        }

        private static func requirement(_ argument: LabeledExprSyntax) -> Package.Requirement? {
            if let label = argument.label?.text { return requirement(label, of: text(argument.expression)) }
            if let call = Self(argument.expression), let factory = call.factory {
                return requirement(factory, of: call.syntax.arguments.first.flatMap { text($0.expression) })
            }
            return range(argument.expression)
        }

        private static func requirement(_ kind: Swift::String, of text: Swift::String?) -> Package.Requirement? {
            guard let text else { return nil }
            let version = Version.Semantic(parsing: text)
            return switch kind {
            case "from", "upToNextMajor": version.map { .from($0) }
            case "upToNextMinor": version.map { .upToNextMinor(from: $0) }
            case "exact": version.map { .exact($0) }
            case "branch": Git.Branch(rawValue: text).map { .branch($0) }
            case "revision": Git.Object.ID(rawValue: text).map { .revision($0) }
            default: nil
            }
        }

        private static func range(_ value: ExprSyntax) -> Package.Requirement? {
            guard let elements = value.as(SequenceExprSyntax.self)?.elements.map({ $0 }), elements.count == 3,
                let mark = elements[1].as(BinaryOperatorExprSyntax.self)?.operator.text,
                let lower = text(elements[0]).flatMap({ Version.Semantic(parsing: $0) }),
                let upper = text(elements[2]).flatMap({ Version.Semantic(parsing: $0) })
            else { return nil }
            return switch mark {
            case "..<": .range(.init(lower: .inclusive(lower), upper: .exclusive(upper)))
            case "...": .range(.init(lower: .inclusive(lower), upper: .inclusive(upper)))
            default: nil
            }
        }
    }
#endif
