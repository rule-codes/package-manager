extension Package.Manifest.Identity.Conflict {

    @frozen public enum Source: Swift.Sendable, Swift.Hashable {
        case manifest
        case pin
    }
}
