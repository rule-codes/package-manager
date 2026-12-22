extension Package.Dependency.Declaration.Parser {
    // UNFROZEN: a list of failures, which grows as the package does.
    public enum Error: Swift::Error, Equatable {
        case invalidUTF8
        case unterminatedBlockComment(line: Swift::Int)
        case unterminatedString(line: Swift::Int)
    }
}

extension Package.Dependency.Declaration.Parser.Error: CustomStringConvertible {
    public var description: Swift::String {
        switch self {
        case .invalidUTF8:
            "manifest is not UTF-8"

        case .unterminatedBlockComment(let line):
            "unterminated block comment beginning at line \(line)"

        case .unterminatedString(let line):
            "unterminated string literal beginning at line \(line)"
        }
    }
}

extension Package.Dependency.Declaration.Parser.Error: Swift.Hashable {}
