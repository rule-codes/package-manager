extension Package.Dependency.Declaration.Parser {
    struct Pin: Swift::Hashable, Swift::Sendable {
        let dependency: [Token.Kind]
        let requirement: Swift::String
        let value: [Token.Kind]
    }
}
