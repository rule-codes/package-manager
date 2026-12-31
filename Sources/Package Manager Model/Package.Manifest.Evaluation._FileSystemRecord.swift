#if !hasFeature(Embedded)
    internal import Path

    extension Package.Manifest.Evaluation {

        internal struct _FileSystemRecord: Decodable {
            let identity: Swift::String
            let path: Path::Path
            let productFilter: [Swift::String]?
            let traits: [_TraitWire]?
        }
    }
#endif
