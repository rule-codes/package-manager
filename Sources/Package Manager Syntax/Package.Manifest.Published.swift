#if SwiftSyntax
    public import Package_Registry
    public import Path

    extension Package.Manifest {

        // UNFROZEN: a form still being designed, which gains fields.
        public struct Published: Swift::Hashable {
            public let text: Swift::String
            let folders: [Folder]
        }
    }

    extension Package.Manifest.Published {
        public init(
            _ source: Swift::String,
            replacing place: (Package.Manifest.Declaration.Dependency.Address) -> (id: Package.Registry.Identifier, requirement: Package.Requirement)?
        ) throws(Error) {
            var writing = try Writing(source)
            try writing.products()
            try writing.targets()
            try writing.dependencies(place)
            try writing.references()
            self.init(text: writing.text, folders: writing.folders)
        }

        public func holds(_ file: Path::Path) -> Swift::Bool {
            let parts = Folder.parts(of: file)
            let nearest = folders.lazy.filter { parts.starts(with: $0.parts) }.max { $0.parts.count < $1.parts.count }
            return nearest?.stays ?? (parts.count == 1)
        }
    }
#endif
