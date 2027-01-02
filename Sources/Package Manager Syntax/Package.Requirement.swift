#if SwiftSyntax
    internal import Git

    extension Package.Requirement {
        var argument: Swift::String? {
            switch self {
            case .from(let version), .upToNextMajor(from: let version): "from: \"\(version)\""
            case .upToNextMinor(from: let version): ".upToNextMinor(from: \"\(version)\")"
            case .exact(let version): "exact: \"\(version)\""
            case .branch, .revision: nil

            case .range(let range):
                switch (range.lower, range.upper) {
                case (.inclusive(let lower), .exclusive(let upper)): "\"\(lower)\"..<\"\(upper)\""
                case (.inclusive(let lower), .inclusive(let upper)): "\"\(lower)\"...\"\(upper)\""
                default: nil
                }
            }
        }
    }
#endif
