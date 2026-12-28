extension Package.Dependency.Declaration.Parser {

    struct Cursor: ~Swift::Escapable {

        private let bytes: Swift::Span<Swift::UInt8>

        private(set) var offset = 0

        private(set) var line = 1

        @_lifetime(copy bytes)
        init(_ bytes: Swift::Span<Swift::UInt8>) {
            self.bytes = bytes
        }
    }
}

extension Package.Dependency.Declaration.Parser.Cursor {

    var byte: Swift::UInt8? {
        offset < bytes.count ? bytes[offset] : nil
    }

    @_lifetime(self: copy self)
    mutating func advance() {
        guard offset < bytes.count else { return }
        if bytes[offset] == 0x0A { line += 1 }
        offset += 1
    }

    @_lifetime(self: copy self)
    mutating func skip(_ expected: Swift::UInt8) -> Swift::Bool {
        guard byte == expected else { return false }
        advance()
        return true
    }

    @_lifetime(self: copy self)
    mutating func skip(_ first: Swift::UInt8, _ second: Swift::UInt8) -> Swift::Bool {
        var ahead = self
        guard ahead.skip(first), ahead.skip(second) else { return false }
        self = ahead
        return true
    }

    @_lifetime(self: copy self)
    mutating func skip(quotes multiline: Swift::Bool) -> Swift::Bool {
        guard multiline else { return skip(0x22) }
        var ahead = self
        guard ahead.skip(0x22, 0x22), ahead.skip(0x22) else { return false }
        self = ahead
        return true
    }

    @_lifetime(self: copy self)
    mutating func skip(hashesOf opening: borrowing Self) -> Swift::Bool {
        var ahead = self
        var opening = copy opening
        while opening.skip(0x23) {
            guard ahead.skip(0x23) else { return false }
        }
        self = ahead
        return true
    }
}
