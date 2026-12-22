public import Git
public import Package_Manager_Model

extension Package.Manifest.Dependency {

    // UNFROZEN: a record still being designed, which gains fields.
    public struct Repository: Swift.Sendable, Swift.Hashable {
        public let url: Location
        public let branch: Git.Branch?
        public let document: Swift.String

        public init(url: Location, branch: Git.Branch?, document: Swift.String) {
            self.url = url
            self.branch = branch
            self.document = document
        }
    }
}

extension Package.Manifest.Dependency.Repository {

    public static func all(
        in source: Swift.String,
        document: Swift.String
    ) -> [Self] {
        Package.Manifest.Clause.all(in: Package.Manifest.Source.code(in: source)).compactMap {
            clause in
            clause.declared.url.map {
                Self(url: $0, branch: clause.declared.branch, document: document)
            }
        }
    }
}
