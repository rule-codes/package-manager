public import Package_Manager_Model

extension Package.Manifest {

    @frozen public struct Clause: Swift.Equatable {

        public let text: Swift.String

        public let range: Swift.Range<Swift.Int>

        internal let source: Swift.String
    }
}

extension Package.Manifest.Clause {

    public static func all(in source: Swift.String) -> [Self] {
        var clauses: [Self] = []
        _ = first(in: source) { clause in
            clauses.append(clause)
            return false
        }
        return clauses
    }

    public static func url(
        identity: Swift.String,
        in source: Swift.String
    ) -> Self? {
        first(in: source) { clause in
            clause.declared.url.map { Self.identity(ofURL: $0) == identity } ?? false
        }
    }

    public var declared: Declared {
        Declared(text)
    }

    public func replacing(with replacement: Swift.String) -> Swift.String {
        let before = Swift.Substring(source.utf8.prefix(max(0, range.lowerBound)))
        let after = Swift.Substring(source.utf8.dropFirst(max(0, range.upperBound)))
        return before + replacement + after
    }

    public static func identity(ofURL url: Package.Manifest.Dependency.Location) -> Swift.String {
        let slash = Swift.UInt8(ascii: "/" as Swift.Unicode.Scalar)
        var value = Swift.Substring(url.text).utf8
        while value.last == slash { value = value.dropLast() }
        if value.suffix(4).elementsEqual(".git".utf8) { value = value.dropLast(4) }
        while value.last == slash { value = value.dropLast() }
        if let separator = value.lastIndex(of: slash) { value = value[value.index(after: separator)...] }
        return Swift.Substring(value).lowercased()
    }
}

extension Package.Manifest.Clause {

    internal static func first(
        in source: Swift.String,
        where matches: (Self) -> Swift.Bool
    ) -> Self? {
        let quote = Swift.UInt8(ascii: "\"" as Swift.Unicode.Scalar)
        let backslash = Swift.UInt8(ascii: "\\" as Swift.Unicode.Scalar)
        let open = Swift.UInt8(ascii: "(" as Swift.Unicode.Scalar)
        let close = Swift.UInt8(ascii: ")" as Swift.Unicode.Scalar)
        let dot = Swift.UInt8(ascii: "." as Swift.Unicode.Scalar)
        let marker: Swift.String = ".package"
        let name = marker.utf8Span.span
        let bytes = source.utf8Span.span

        var index = 0
        while index < bytes.count {
            guard bytes[index] == dot else {
                index += 1
                continue
            }
            let start = index
            var matched = 0
            while matched < name.count, index < bytes.count, bytes[index] == name[matched] {
                matched += 1
                index += 1
            }
            guard matched == name.count else { continue }
            while index < bytes.count, isSpace(bytes[index]) { index += 1 }
            guard index < bytes.count, bytes[index] == open else { continue }

            var parentheses = Package.Manifest.Source.Nesting()
            var insideString = false
            var escaped = false
            while index < bytes.count {
                let byte = bytes[index]
                index += 1
                if insideString {
                    if escaped {
                        escaped = false
                    } else if byte == backslash {
                        escaped = true
                    } else if byte == quote {
                        insideString = false
                    }
                } else if byte == quote {
                    insideString = true
                } else if byte == open {
                    parentheses.open()
                } else if byte == close {
                    parentheses.close()
                    if parentheses.isEmpty { break }
                }
            }
            guard parentheses.isEmpty else { return nil }

            let text = source.utf8.prefix(index).dropFirst(max(0, start))
            let clause = Self(
                text: Swift.String(Swift.Substring(text)),
                range: start..<(start + text.count),
                source: source
            )
            if matches(clause) { return clause }
        }
        return nil
    }

    private static func isSpace(_ byte: Swift.UInt8) -> Swift.Bool {
        byte == Swift.UInt8(ascii: " " as Swift.Unicode.Scalar)
            || byte == Swift.UInt8(ascii: "\t" as Swift.Unicode.Scalar)
            || byte == Swift.UInt8(ascii: "\n" as Swift.Unicode.Scalar)
            || byte == Swift.UInt8(ascii: "\r" as Swift.Unicode.Scalar)
    }
}

extension Package.Manifest.Clause: Swift.Hashable {}
