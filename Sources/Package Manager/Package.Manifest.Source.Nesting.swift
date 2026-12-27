internal import Package_Manager_Model

extension Package.Manifest.Source {

    internal struct Nesting {

        private var depth = 0
    }
}

extension Package.Manifest.Source.Nesting {

    internal var isEmpty: Swift.Bool { depth == 0 }

    internal mutating func open() { depth += 1 }

    internal mutating func close() { depth -= 1 }
}
