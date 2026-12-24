public import Byte

extension Package.Manifest {

    public static func pins(
        from before: [Byte],
        to after: [Byte]
    ) throws(Package.Dependency.Declaration.Parser.Error) -> Swift::Bool {
        let parser = Package.Dependency.Declaration.Parser()
        var held = [Package.Dependency.Declaration.Parser.Pin: Swift::Int]()
        for pin in parser.pins(in: try parser.tokenize(before.lazy.map(\.underlying))) {
            held[pin, default: 0] += 1
        }
        for pin in parser.pins(in: try parser.tokenize(after.lazy.map(\.underlying))) {
            guard let count = held[pin], count > 0 else { return true }
            held[pin] = count - 1
        }
        return false
    }
}
