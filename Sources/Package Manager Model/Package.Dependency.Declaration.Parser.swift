public import Byte

extension Package.Dependency.Declaration {

    @frozen public struct Parser {
        public init() {}
    }
}

extension Package.Dependency.Declaration.Parser {
    public func parse(_ bytes: [Byte]) throws(Error) -> [Package.Dependency.Declaration] {
        guard let source = Swift::String(validating: bytes.map(\.underlying), as: Swift::UTF8.self) else {
            throw .invalidUTF8
        }
        var declarations = [Package.Dependency.Declaration]()
        var rest = Swift::ArraySlice(try tokenize(source))
        while var call = Call(in: rest, where: { $0 == "package" }) {
            declarations.append(declaration(of: &call))
            rest = call.rest
        }
        return declarations
    }

    private func declaration(of call: inout Call) -> Package.Dependency.Declaration {
        let line = call.line
        var url: Swift::ArraySlice<Token>?
        var path: Swift::ArraySlice<Token>?
        var registry: Swift::ArraySlice<Token>?
        while let argument = call.next() {
            switch label(of: argument) {
            case "url": url = argument.dropFirst(2)
            case "path": path = argument.dropFirst(2)
            case "id": registry = argument.dropFirst(2)
            default: break
            }
        }
        guard call.isClosed else {
            return .malformed("package declaration has no closing parenthesis", line: line)
        }
        if let url { return self.argument(url, kind: .url, line: line) }
        if let path { return self.argument(path, kind: .path, line: line) }
        if let registry { return self.argument(registry, kind: .registry, line: line) }
        return .malformed("package declaration has no url, path, or id argument", line: line)
    }

    private func argument(
        _ tokens: Swift::ArraySlice<Token>,
        kind: Argument,
        line: Swift::Int
    ) -> Package.Dependency.Declaration {
        guard case .string(let value, interpolated: false) = tokens.first?.kind else {
            return .malformed("package \(kind.label) is not a static string literal", line: line)
        }
        guard tokens.count == 1 else {
            return .malformed("package \(kind.label) is not a single string literal", line: line)
        }
        return switch kind {
        case .url: .url(value, line: line)
        case .path: .path(value, line: line)
        case .registry: .registry(value, line: line)
        }
    }

    private func label(of argument: Swift::ArraySlice<Token>) -> Swift::String? {
        guard
            case .identifier(let label) = argument.first?.kind,
            argument.dropFirst().first?.kind == .punctuation(0x3A)
        else { return nil }
        return label
    }
}

extension Package.Dependency.Declaration.Parser.Argument {
    fileprivate var label: Swift::String {
        switch self {
        case .url: "url"
        case .path: "path"
        case .registry: "id"
        }
    }
}

extension Package.Dependency.Declaration.Parser {
    func pins(in tokens: [Token]) -> [Pin] {
        var pins = [Pin]()
        var rest = Swift::ArraySlice(tokens)
        while var call = Call(in: rest, where: { $0 == "package" }) {
            rest = call.rest
            var dependency = [Token.Kind]()
            var requirements = [(requirement: Swift::String, value: [Token.Kind])]()
            while let argument = call.next() {
                switch label(of: argument) {
                case "url", "path", "id":
                    dependency = argument.dropFirst(2).map(\.kind)

                case let requirement? where requirement == "exact" || requirement == "revision":
                    requirements.append((requirement, argument.dropFirst(2).map(\.kind)))

                case nil:
                    if let requirement = requirement(in: argument) { requirements.append(requirement) }

                default: break
                }
            }
            pins += requirements.map {
                Pin(dependency: dependency, requirement: $0.requirement, value: $0.value)
            }
        }
        return pins
    }

    private func requirement(
        in argument: Swift::ArraySlice<Token>
    ) -> (requirement: Swift::String, value: [Token.Kind])? {
        guard argument.last?.kind == .punctuation(0x29) else { return nil }
        guard let call = Call(in: argument, where: { $0 == "exact" || $0 == "revision" }) else { return nil }
        return (call.name, call.rest.dropLast().map(\.kind))
    }
}

extension Package.Dependency.Declaration.Parser {
    func tokenize(_ source: Swift::String) throws(Error) -> [Token] {
        var tokens = [Token]()
        var cursor = Cursor(source.utf8Span.span)

        while let byte = cursor.byte {
            let line = cursor.line
            if Self.isWord(byte) {
                let start = cursor.offset
                while let byte = cursor.byte, Self.isWord(byte) { cursor.advance() }
                let text = Swift::String(Swift::Substring(source.utf8.prefix(cursor.offset).dropFirst(start)))
                tokens.append(Token(kind: Self.isDigit(byte) ? .number(text) : .identifier(text), line: line))
            } else if Self.isPunctuation(byte) {
                tokens.append(Token(kind: .punctuation(byte), line: line))
                cursor.advance()
            } else if cursor.skip(0x2F, 0x2F) {
                while let byte = cursor.byte, byte != 0x0A { cursor.advance() }
            } else if cursor.skip(0x2F, 0x2A) {
                try comment(from: line, in: &cursor)
            } else if byte == 0x22 || byte == 0x23, let kind = try string(at: &cursor) {
                tokens.append(Token(kind: kind, line: line))
            } else {
                cursor.advance()
            }
        }
        return tokens
    }

    @_lifetime(cursor: copy cursor)
    private func comment(from line: Swift::Int, in cursor: inout Cursor) throws(Error) {
        var comments = Package.Manifest.Nesting()
        comments.open()
        while !comments.isEmpty {
            if cursor.skip(0x2F, 0x2A) {
                comments.open()
            } else if cursor.skip(0x2A, 0x2F) {
                comments.close()
            } else if cursor.byte == nil {
                throw .unterminatedBlockComment(line: line)
            } else {
                cursor.advance()
            }
        }
    }

    @_lifetime(cursor: copy cursor)
    private func string(at cursor: inout Cursor) throws(Error) -> Token.Kind? {
        let opening = cursor
        var ahead = cursor
        while ahead.skip(0x23) {}
        let isMultiline = ahead.skip(quotes: true)
        guard isMultiline || ahead.skip(quotes: false) else { return nil }
        let isRaw = opening.byte == 0x23
        var content = [Swift::UInt8]()
        var isInterpolated = false

        while let byte = ahead.byte {
            var closing = ahead
            if closing.skip(quotes: isMultiline), closing.skip(hashesOf: opening) {
                cursor = closing
                return .string(Swift::String(decoding: content, as: Swift::UTF8.self), interpolated: isInterpolated)
            }
            guard byte != 0x0A || isMultiline else { break }
            ahead.advance()
            var escape = ahead
            guard byte == 0x5C, escape.skip(hashesOf: opening), let marker = escape.byte else {
                content.append(byte)
                continue
            }
            if marker == 0x28 {
                isInterpolated = true
            } else if !isRaw, let escaped = Self.escaped(marker) {
                content.append(escaped)
            } else {
                content.append(byte)
                continue
            }
            escape.advance()
            ahead = escape
        }
        throw .unterminatedString(line: opening.line)
    }

    private static func escaped(_ marker: Swift::UInt8) -> Swift::UInt8? {
        switch marker {
        case 0x30: 0x00
        case 0x6E: 0x0A
        case 0x72: 0x0D
        case 0x74: 0x09
        case 0x22, 0x5C: marker
        default: nil
        }
    }

    private static func isWord(_ byte: Swift::UInt8) -> Swift::Bool {
        switch byte {
        case 0x5F, 0x41...0x5A, 0x61...0x7A: true
        default: isDigit(byte)
        }
    }

    private static func isDigit(_ byte: Swift::UInt8) -> Swift::Bool {
        (0x30...0x39).contains(byte)
    }

    private static func isPunctuation(_ byte: Swift::UInt8) -> Swift::Bool {
        switch byte {
        case 0x2E, 0x28, 0x29, 0x5B, 0x5D, 0x7B, 0x7D, 0x3A, 0x2C: true
        default: false
        }
    }
}

extension Package.Dependency.Declaration.Parser: Swift.Equatable {}
extension Package.Dependency.Declaration.Parser: Swift.Hashable {}
