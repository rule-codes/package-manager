extension Package.Dependency.Declaration.Parser {

    struct Call {

        let name: Swift::String

        let line: Swift::Int

        private(set) var isClosed = false

        private(set) var rest: Swift::ArraySlice<Token>

        private var isRead = false

        init?(in tokens: Swift::ArraySlice<Token>, where isNamed: (Swift::String) -> Swift::Bool) {
            var rest = tokens
            while true {
                rest = rest.drop { token in
                    if case .punctuation(0x2E) = token.kind { false } else { true }
                }
                guard let dot = rest.popFirst() else { return nil }
                guard
                    case .identifier(let name) = rest.first?.kind,
                    isNamed(name),
                    rest.dropFirst().first?.kind == .punctuation(0x28)
                else { continue }
                self.name = name
                self.line = dot.line
                self.rest = rest.dropFirst(2)
                return
            }
        }
    }
}

extension Package.Dependency.Declaration.Parser.Call {

    typealias Token = Package.Dependency.Declaration.Parser.Token

    mutating func next() -> Swift::ArraySlice<Token>? {
        guard !isRead else { return nil }
        var nesting = Package.Manifest.Nesting()
        let argument = rest.prefix { token in
            switch token.kind {
            case .punctuation(0x28), .punctuation(0x5B), .punctuation(0x7B):
                nesting.open()
                return true

            case .punctuation(0x29), .punctuation(0x5D), .punctuation(0x7D):
                guard !nesting.isEmpty else { return false }
                nesting.close()
                return true

            case .punctuation(0x2C):
                return !nesting.isEmpty

            default:
                return true
            }
        }
        rest = rest.dropFirst(argument.count)
        let end = rest.popFirst()?.kind
        isRead = end != .punctuation(0x2C)
        isClosed = isRead && end != nil
        return argument
    }
}
