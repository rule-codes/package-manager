#if !hasFeature(Embedded)
    extension Package.Manifest._SourceControlRecord._Location {

        internal struct _Remote: Codable {
            let urlString: Swift::String
        }
    }
#endif
