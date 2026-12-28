extension Package.Manifest {

    @frozen @usableFromInline package struct Nesting {

        @usableFromInline internal var depth = 0

        @inlinable package init() {}
    }
}

extension Package.Manifest.Nesting {

    @inlinable package var isEmpty: Swift::Bool { depth == 0 }

    @inlinable package mutating func open() { depth += 1 }

    @inlinable package mutating func close() { depth -= 1 }
}
