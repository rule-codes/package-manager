extension Package {

    @frozen public struct Identity: Swift::Hashable {

        public let scope: Swift::String

        public let name: Swift::String

        public init(scope: Swift::String, name: Swift::String) {
            self.scope = scope
            self.name = name
        }
    }
}
