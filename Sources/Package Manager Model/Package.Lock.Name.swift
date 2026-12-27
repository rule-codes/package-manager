public import Path

extension Package.Lock {

    public struct Name: Swift::Sendable, Swift::Hashable {

        public let value: Swift::String

        public init(value: Swift::String) {
            self.value = value
        }
    }
}

extension Package.Lock.Name {

    public init?(scratch: Path::Path) {
        let path = scratch.string
        guard path.hasPrefix("/") else { return nil }
        let components = path.split(separator: "/")
        guard !components.isEmpty else { return nil }
        let joined = components.joined(separator: "_").map { $0 == ":" ? "_" : $0 }
        var bytes = Swift::String("_" + Swift::String(joined) + ".lock").utf8[...].suffix(255)
        while let first = bytes.first, first & 0b1100_0000 == 0b1000_0000 { bytes = bytes.dropFirst() }
        self.init(value: Swift::String(decoding: bytes, as: Swift::UTF8.self))
    }
}
