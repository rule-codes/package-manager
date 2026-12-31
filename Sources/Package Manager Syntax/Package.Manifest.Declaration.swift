#if SwiftSyntax
    public import SwiftSyntax

    extension Package.Manifest {

        // UNFROZEN: a record of what a manifest writes, which gains fields as SwiftPM does.
        public struct Declaration: Swift::Sendable, Swift::Hashable {
            public internal(set) var name: Swift::String?
            public internal(set) var position: AbsolutePosition?
            public internal(set) var products: [Product] = []
            public internal(set) var executables: [Product] = []
            public internal(set) var targets: [Target] = []
            public internal(set) var traits: [Swift::String] = []
            public internal(set) var defaults: [Swift::String] = []
            public internal(set) var enabled: [Swift::String: [Swift::String]] = [:]
            public internal(set) var dependencies: [Dependency] = []
            public internal(set) var pluginPackages: Swift::Set<Swift::String> = []
            public internal(set) var unhandledSourceShape: Swift::String?

            init() {}
        }
    }

    extension Package.Manifest.Declaration {
        public init(tree: SourceFileSyntax) {
            var gathering = Gathering(of: tree)
            for call in Package.Manifest.Call.all(in: tree) { gathering.read(call) }
            self = gathering.declaration
            let names = Swift::Set(targets.map(\.name))
            for target in targets.indices {
                for edge in targets[target].edges.indices {
                    guard case .target(let name) = targets[target].edges[edge].reference, !names.contains(name) else { continue }
                    targets[target].edges[edge].reference = .product(name, package: name)
                }
            }
        }

        public var defaultTraits: Swift::Set<Swift::String> {
            var on: Swift::Set<Swift::String> = []
            var stack = defaults
            while let name = stack.popLast() {
                guard on.insert(name).inserted else { continue }
                stack += enabled[name] ?? []
            }
            return on
        }

        public func target(named name: Swift::String) -> Target? {
            targets.first { $0.name == name }
        }

        public func macros(implementedBy name: Swift::String) -> [Swift::String] {
            targets.filter { $0.kind == .macro && $0.edges.contains { $0.reference == .target(name) } }.map(\.name)
        }
    }
#endif
