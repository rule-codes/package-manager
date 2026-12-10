extension Package.Manifest.Identity.Conflict {

    @frozen public enum Error: Swift.Error, Swift.Sendable, Swift.Equatable {

        case resolved(document: Swift.String)
    }
}
