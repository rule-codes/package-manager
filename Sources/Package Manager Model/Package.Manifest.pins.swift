public import Byte

extension Package.Manifest {

    public static func pins(
        from before: [Byte],
        to after: [Byte]
    ) throws(Package.Dependency.Declaration.Parser.Error) -> Swift::Bool {
        let parser = Package.Dependency.Declaration.Parser()
        let source = Swift::String(decoding: before.map(\.underlying), as: Swift::UTF8.self)
        let edited = Swift::String(decoding: after.map(\.underlying), as: Swift::UTF8.self)
        var held = Swift::Dictionary(grouping: parser.pins(in: try parser.tokenize(source))) { $0 }
        for pin in parser.pins(in: try parser.tokenize(edited)) {
            guard held[pin]?.popLast() != nil else { return true }
        }
        return false
    }
}
