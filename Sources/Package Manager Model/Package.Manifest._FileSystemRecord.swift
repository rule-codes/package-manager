internal import Path

extension Package.Manifest {

    internal struct _FileSystemRecord: Codable {
        let identity: Swift::String
        let path: Path::Path
    }
}
