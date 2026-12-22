public import Package_Manager_Model

extension Package.Manifest {

    @frozen public struct Clause: Swift.Equatable {

        public let text: Swift.String

        public let range: Swift.Range<Swift.Int>
    }
}

extension Package.Manifest.Clause {

    public static func all(in source: Swift.String) -> [Self] {
        var clauses: [Self] = []
        var index = 0
        while let clause = first(in: source, from: index) {
            clauses.append(clause)
            index = clause.range.upperBound
        }
        return clauses
    }

    public static func url(
        identity: Swift.String,
        in source: Swift.String
    ) -> Self? {
        var index = 0
        while let clause = first(in: source, from: index) {
            if let url = clause.declared.url, Self.identity(ofURL: url) == identity {
                return clause
            }
            index = clause.range.upperBound
        }
        return nil
    }

    public var declared: Declared {
        Declared(text)
    }

    public func replacing(
        with replacement: Swift.String,
        in source: Swift.String
    ) -> Swift.String {
        let bytes = [Swift.UInt8](source.utf8)
        var result = [Swift.UInt8]()
        result.reserveCapacity(bytes.count)
        result.append(contentsOf: bytes[bytes.startIndex..<range.lowerBound])
        result.append(contentsOf: replacement.utf8)
        result.append(contentsOf: bytes[range.upperBound..<bytes.endIndex])
        return Swift.String(decoding: result, as: Swift.UTF8.self)
    }

    public static func identity(ofURL url: Package.Manifest.Dependency.Location) -> Swift.String {
        var value = Swift.Substring(url.text)
        while value.last == "/" { value = value.dropLast() }
        if value.hasSuffix(".git") { value = value.dropLast(4) }
        let component =
            value.split(separator: "/").last.map(Swift.String.init) ?? Swift.String(value)
        return component.lowercased()
    }
}

extension Package.Manifest.Clause {

    internal static func first(in source: Swift.String, from: Swift.Int) -> Self? {
        let bytes = source.utf8Span.span
        let marker: Swift.String = ".package"
        let length = marker.utf8.count
        var index = from
        while let start = firstIndex(of: marker, in: bytes, from: index) {
            var openParen = start + length
            while openParen < bytes.count,
                bytes[openParen] == Swift.UInt8(ascii: " " as Swift.Unicode.Scalar)
                    || bytes[openParen] == Swift.UInt8(ascii: "\t" as Swift.Unicode.Scalar)
                    || bytes[openParen] == Swift.UInt8(ascii: "\n" as Swift.Unicode.Scalar)
                    || bytes[openParen] == Swift.UInt8(ascii: "\r" as Swift.Unicode.Scalar)
            {
                openParen += 1
            }
            guard openParen < bytes.count,
                bytes[openParen] == Swift.UInt8(ascii: "(" as Swift.Unicode.Scalar)
            else {
                index = start + length
                continue
            }
            guard let close = closingParen(in: bytes, after: openParen + 1) else { return nil }
            let range = start..<(close + 1)
            return .init(text: text(of: range, in: source), range: range)
        }
        return nil
    }

    internal static func text(
        of range: Swift.Range<Swift.Int>,
        in source: Swift.String
    ) -> Swift.String {
        let lower = source.utf8.index(source.utf8.startIndex, offsetBy: range.lowerBound)
        let upper = source.utf8.index(lower, offsetBy: range.count)
        return Swift.String(decoding: source.utf8[lower..<upper], as: Swift.UTF8.self)
    }

    private static func closingParen(in bytes: Swift.Span<Swift.UInt8>, after start: Swift.Int) -> Swift.Int? {
        let quote = Swift.UInt8(ascii: "\"" as Swift.Unicode.Scalar)
        let backslash = Swift.UInt8(ascii: "\\" as Swift.Unicode.Scalar)
        let open = Swift.UInt8(ascii: "(" as Swift.Unicode.Scalar)
        let close = Swift.UInt8(ascii: ")" as Swift.Unicode.Scalar)

        var depth = 1
        var index = start
        var insideString = false
        var escaped = false
        while index < bytes.count {
            let byte = bytes[index]
            if insideString {
                if escaped {
                    escaped = false
                } else if byte == backslash {
                    escaped = true
                } else if byte == quote {
                    insideString = false
                }
            } else {
                switch byte {
                case quote: insideString = true

                case open: depth += 1

                case close:
                    depth -= 1
                    if depth == 0 { return index }

                default: break
                }
            }
            index += 1
        }
        return nil
    }

    internal static func firstIndex(
        of needle: Swift.String,
        in haystack: Swift.Span<Swift.UInt8>,
        from: Swift.Int
    ) -> Swift.Int? {
        let needle = needle.utf8Span.span
        guard needle.count > 0, haystack.count >= needle.count else { return nil }
        var start = from
        let last = haystack.count - needle.count
        while start <= last {
            var offset = 0
            while offset < needle.count, haystack[start + offset] == needle[offset] {
                offset += 1
            }
            if offset == needle.count { return start }
            start += 1
        }
        return nil
    }
}

extension Package.Manifest.Clause: Swift.Hashable {}
