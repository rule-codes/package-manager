extension Package.Manifest.Identity.Conflict {

    @frozen public enum Disposition: Swift.Sendable, Swift.Hashable {
        case fatal
        case stalePin
    }
}
