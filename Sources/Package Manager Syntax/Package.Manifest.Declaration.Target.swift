#if SwiftSyntax
    public import Path
    public import SwiftSyntax

    extension Package.Manifest.Declaration {

        // UNFROZEN: a record of what a manifest writes, which gains fields as SwiftPM does.
        public struct Target: Swift::Sendable, Swift::Hashable {
            public let name: Swift::String
            public let kind: Package.Manifest.Target.Kind
            public let path: Path::Path?
            public let position: AbsolutePosition
            public internal(set) var edges: [Edge]
            public let excluded: [Swift::String]
            public let copied: [Swift::String]
            public let c: Swift::Bool
        }
    }

    extension Package.Manifest.Declaration.Target {
        public var folder: Path::Path? {
            let home =
                switch kind {
                case .test: "Tests"
                case .plugin: "Plugins"
                default: "Sources"
                }
            return path ?? Path::Path(checking: "\(home)/\(name)")
        }
    }
#endif
