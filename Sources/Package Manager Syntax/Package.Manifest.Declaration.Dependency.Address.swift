#if SwiftSyntax
    public import Git
    public import Path

    extension Package.Manifest.Declaration.Dependency {

        // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
        public enum Address: Swift::Sendable, Swift::Hashable {
            case url(Swift::String)
            case path(Swift::String)
            case registry(Swift::String)
        }
    }

    extension Package.Manifest.Declaration.Dependency.Address {
        public init?(_ label: Swift::String, _ text: Swift::String) {
            switch label {
            case "url": self = .url(text)
            case "path": self = .path(text)
            case "id": self = .registry(text)
            default: return nil
            }
        }

        public var location: Git.Remote.Location? {
            if case .url(let text) = self { Git.Remote.Location(rawValue: text) } else { nil }
        }

        public var path: Path::Path? {
            if case .path(let text) = self { Path::Path(checking: text) } else { nil }
        }

        public var identity: Swift::String {
            let last =
                switch self {
                case .url(let text), .path(let text): Self.last(of: text, after: "/")
                case .registry(let text): Self.last(of: text, after: ".")
                }
            return (last.hasSuffix(".git") ? last.dropLast(4) : last).lowercased()
        }

        private static func last(of text: Swift::String, after separator: Swift::Character) -> Swift::Substring {
            var rest = Swift::Substring(text)
            while rest.last == separator { rest.removeLast() }
            return rest.lastIndex(of: separator).map { rest[$0...].dropFirst() } ?? rest
        }
    }
#endif
