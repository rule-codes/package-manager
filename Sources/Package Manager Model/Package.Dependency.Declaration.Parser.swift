public import Byte

extension Package.Dependency.Declaration {

    @frozen public struct Parser {
        public init() {}
    }
}

extension Package.Dependency.Declaration.Parser {
    public func parse(_ bytes: [Byte]) throws(Error) -> [Package.Dependency.Declaration] {

        let source = bytes.map(\.underlying)
        guard Swift::String(validating: source, as: Swift::UTF8.self) != nil else {
            throw .invalidUTF8
        }
        let tokens = try tokenize(source)
        var declarations = [Package.Dependency.Declaration]()
        var index = 0

        while index + 2 < tokens.count {
            guard
                tokens[index].kind == .punctuation(0x2E),
                tokens[index + 1].kind == .identifier("package"),
                tokens[index + 2].kind == .punctuation(0x28)
            else {
                index += 1
                continue
            }

            let parsed = declaration(in: tokens, openingAt: index + 2)
            declarations.append(parsed.declaration)
            index = parsed.next
        }
        return declarations
    }

    private func declaration(
        in tokens: [Token],
        openingAt opening: Swift::Int
    ) -> (declaration: Package.Dependency.Declaration, next: Swift::Int) {
        let line = tokens[opening].line
        var depth = 1
        var index = opening + 1
        var url: (Token, Swift::Int)?
        var path: (Token, Swift::Int)?
        var registry: (Token, Swift::Int)?

        while index < tokens.count {
            switch tokens[index].kind {
            case .punctuation(0x28), .punctuation(0x5B), .punctuation(0x7B):
                depth += 1

            case .punctuation(0x29), .punctuation(0x5D), .punctuation(0x7D):
                depth -= 1
                if depth == 0 {
                    if let url {
                        return (
                            argument(url.0, end: url.1, kind: .url, line: line),
                            index + 1
                        )
                    }
                    if let path {
                        return (
                            argument(path.0, end: path.1, kind: .path, line: line),
                            index + 1
                        )
                    }
                    if let registry {
                        return (
                            argument(registry.0, end: registry.1, kind: .registry, line: line),
                            index + 1
                        )
                    }
                    return (
                        .malformed(
                            "package declaration has no url, path, or id argument",
                            line: line
                        ),
                        index + 1
                    )
                }

            case .identifier(let label) where depth == 1:
                guard
                    index + 1 < tokens.count,
                    tokens[index + 1].kind == .punctuation(0x3A)
                else {
                    index += 1
                    continue
                }
                let value = index + 2
                let end = argumentEnd(in: tokens, from: value)
                switch label {
                case "url": url = (tokens.element(at: value) ?? tokens[index], end)
                case "path": path = (tokens.element(at: value) ?? tokens[index], end)
                case "id": registry = (tokens.element(at: value) ?? tokens[index], end)
                default: break
                }

            default:
                break
            }
            index += 1
        }

        return (
            .malformed("package declaration has no closing parenthesis", line: line),
            tokens.count
        )
    }

    private func argument(
        _ token: Token,
        end: Swift::Int,
        kind: Argument,
        line: Swift::Int
    ) -> Package.Dependency.Declaration {
        guard case .string(let value, let interpolated) = token.kind, !interpolated else {
            return .malformed("package \(kind.label) is not a static string literal", line: line)
        }
        guard token.offset + 1 == end else {
            return .malformed("package \(kind.label) is not a single string literal", line: line)
        }
        switch kind {
        case .url: return .url(value, line: line)
        case .path: return .path(value, line: line)
        case .registry: return .registry(value, line: line)
        }
    }

    func argumentEnd(in tokens: [Token], from start: Swift::Int) -> Swift::Int {
        var depth = 1
        var index = start
        while index < tokens.count {
            switch tokens[index].kind {
            case .punctuation(0x28), .punctuation(0x5B), .punctuation(0x7B):
                depth += 1

            case .punctuation(0x29), .punctuation(0x5D), .punctuation(0x7D):
                depth -= 1
                if depth == 0 { return index }

            case .punctuation(0x2C) where depth == 1:
                return index

            default:
                break
            }
            index += 1
        }
        return index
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

extension Array {
    fileprivate func element(at index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension Package.Dependency.Declaration.Parser {
    func pins(in tokens: [Token]) -> [Pin] {
        var pins = [Pin]()
        var index = 0
        while index + 2 < tokens.count {
            guard
                tokens[index].kind == .punctuation(0x2E),
                tokens[index + 1].kind == .identifier("package"),
                tokens[index + 2].kind == .punctuation(0x28)
            else {
                index += 1
                continue
            }

            var dependency = [Token.Kind]()
            var requirements = [(requirement: Swift::String, value: [Token.Kind])]()
            var start = index + 3
            while start < tokens.count {
                let end = argumentEnd(in: tokens, from: start)
                let argument = tokens[start..<end].map(\.kind)
                switch label(of: argument) {
                case "url", "path", "id": dependency = [Token.Kind](argument.dropFirst(2))

                case "exact": requirements.append(("exact", [Token.Kind](argument.dropFirst(2))))

                case "revision":
                    requirements.append(("revision", [Token.Kind](argument.dropFirst(2))))

                case nil:
                    if let requirement = call(in: argument) { requirements.append(requirement) }

                default: break
                }
                guard end < tokens.count, tokens[end].kind == .punctuation(0x2C) else { break }
                start = end + 1
            }

            pins += requirements.map {
                Pin(dependency: dependency, requirement: $0.requirement, value: $0.value)
            }
            index += 3
        }
        return pins
    }

    private func label(of argument: [Token.Kind]) -> Swift::String? {
        guard
            argument.count >= 2,
            case .identifier(let label) = argument[0],
            argument[1] == .punctuation(0x3A)
        else { return nil }
        return label
    }

    private func call(
        in argument: [Token.Kind]
    ) -> (requirement: Swift::String, value: [Token.Kind])? {
        guard argument.last == .punctuation(0x29) else { return nil }
        for index in argument.indices.dropLast(2) {
            guard
                argument[index] == .punctuation(0x2E),
                case .identifier(let name) = argument[index + 1],
                name == "exact" || name == "revision",
                argument[index + 2] == .punctuation(0x28)
            else { continue }
            return (name, [Token.Kind](argument[(index + 3)...].dropLast()))
        }
        return nil
    }
}

extension Package.Dependency.Declaration.Parser {
    func tokenize<Bytes: RandomAccessCollection<UInt8>>(
        _ bytes: Bytes
    ) throws(Error) -> [Token] where Bytes.Index == Swift::Int {
        var tokens = [Token]()
        var index = 0
        var line = 1

        while index < bytes.count {
            let byte = bytes[index]
            if byte == 0x0A {
                line += 1
                index += 1
                continue
            }
            if byte == 0x20 || byte == 0x09 || byte == 0x0D {
                index += 1
                continue
            }
            if byte == 0x2F, index + 1 < bytes.count, bytes[index + 1] == 0x2F {
                index += 2
                while index < bytes.count, bytes[index] != 0x0A { index += 1 }
                continue
            }
            if byte == 0x2F, index + 1 < bytes.count, bytes[index + 1] == 0x2A {
                let start = line
                index += 2
                var depth = 1
                while index < bytes.count, depth > 0 {
                    if bytes[index] == 0x0A {
                        line += 1
                        index += 1
                    } else if bytes[index] == 0x2F,
                        index + 1 < bytes.count,
                        bytes[index + 1] == 0x2A
                    {
                        depth += 1
                        index += 2
                    } else if bytes[index] == 0x2A,
                        index + 1 < bytes.count,
                        bytes[index + 1] == 0x2F
                    {
                        depth -= 1
                        index += 2
                    } else {
                        index += 1
                    }
                }
                guard depth == 0 else { throw .unterminatedBlockComment(line: start) }
                continue
            }
            if let string = try string(in: bytes, at: index, line: &line) {
                tokens.append(
                    .init(
                        kind: .string(string.value, interpolated: string.interpolated),
                        line: string.line,
                        offset: tokens.count
                    )
                )
                index = string.next
                continue
            }
            if Self.identifierHead(byte) {
                let start = index
                index += 1
                while index < bytes.count, Self.identifierBody(bytes[index]) {
                    index += 1
                }
                tokens.append(
                    .init(
                        kind: .identifier(
                            Swift::String(decoding: bytes[start..<index], as: Swift::UTF8.self)
                        ),
                        line: line,
                        offset: tokens.count
                    )
                )
                continue
            }
            if Self.digit(byte) {
                let start = index
                index += 1
                while index < bytes.count, Self.identifierBody(bytes[index]) {
                    index += 1
                }
                tokens.append(
                    .init(
                        kind: .number(
                            Swift::String(decoding: bytes[start..<index], as: Swift::UTF8.self)
                        ),
                        line: line,
                        offset: tokens.count
                    )
                )
                continue
            }
            if Self.punctuation.contains(byte) {
                tokens.append(
                    .init(kind: .punctuation(byte), line: line, offset: tokens.count)
                )
            }
            index += 1
        }
        return tokens
    }

    private func string<Bytes: RandomAccessCollection<UInt8>>(
        in bytes: Bytes,
        at start: Swift::Int,
        line: inout Swift::Int
    ) throws(Error) -> (
        value: Swift::String,
        interpolated: Swift::Bool,
        line: Swift::Int,
        next: Swift::Int
    )? where Bytes.Index == Swift::Int {
        var hashes = 0
        var quote = start
        while quote < bytes.count, bytes[quote] == 0x23 {
            hashes += 1
            quote += 1
        }
        guard quote < bytes.count, bytes[quote] == 0x22 else { return nil }

        let openingLine = line
        let multiline =
            quote + 2 < bytes.count
            && bytes[quote + 1] == 0x22
            && bytes[quote + 2] == 0x22
        var index = quote + (multiline ? 3 : 1)
        var content = [UInt8]()
        var interpolated = false

        while index < bytes.count {
            if closesString(
                bytes,
                at: index,
                hashes: hashes,
                quotes: multiline ? 3 : 1
            ) {
                return (
                    Swift::String(decoding: content, as: Swift::UTF8.self),
                    interpolated,
                    openingLine,
                    index + hashes + (multiline ? 3 : 1)
                )
            }

            let byte = bytes[index]
            if byte == 0x0A {
                line += 1
                guard multiline else { throw .unterminatedString(line: openingLine) }
                content.append(byte)
                index += 1
                continue
            }
            if byte == 0x5C {
                var marker = index + 1
                var matchedHashes = 0
                while marker < bytes.count, bytes[marker] == 0x23, matchedHashes < hashes {
                    marker += 1
                    matchedHashes += 1
                }
                if matchedHashes == hashes, marker < bytes.count {
                    if bytes[marker] == 0x28 {
                        interpolated = true
                        index = marker + 1
                        continue
                    }
                    if hashes == 0 {
                        switch bytes[marker] {
                        case 0x30: content.append(0)
                        case 0x6E: content.append(0x0A)
                        case 0x72: content.append(0x0D)
                        case 0x74: content.append(0x09)
                        case 0x22, 0x5C: content.append(bytes[marker])

                        default:
                            content.append(byte)
                            content.append(bytes[marker])
                        }
                        index = marker + 1
                        continue
                    }
                }
            }
            content.append(byte)
            index += 1
        }
        throw .unterminatedString(line: openingLine)
    }

    private func closesString<Bytes: RandomAccessCollection<UInt8>>(
        _ bytes: Bytes,
        at index: Swift::Int,
        hashes: Swift::Int,
        quotes: Swift::Int
    ) -> Swift::Bool where Bytes.Index == Swift::Int {
        guard index + quotes + hashes <= bytes.count else { return false }
        let closing = index + quotes
        return bytes[index..<closing].allSatisfy { $0 == 0x22 }
            && bytes[closing..<(closing + hashes)].allSatisfy { $0 == 0x23 }
    }

    private static func identifierHead(_ byte: UInt8) -> Swift::Bool {
        byte == 0x5F || (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte)
    }

    private static func identifierBody(_ byte: UInt8) -> Swift::Bool {
        identifierHead(byte) || digit(byte)
    }

    private static func digit(_ byte: UInt8) -> Swift::Bool {
        (0x30...0x39).contains(byte)
    }

    private static let punctuation: Set<UInt8> = [
        0x2E,
        0x28,
        0x29,
        0x5B,
        0x5D,
        0x7B,
        0x7D,
        0x3A,
        0x2C,
    ]
}

extension Package.Dependency.Declaration.Parser: Swift.Equatable {}
extension Package.Dependency.Declaration.Parser: Swift.Hashable {}
