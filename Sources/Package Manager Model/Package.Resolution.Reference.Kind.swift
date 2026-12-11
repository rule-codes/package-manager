extension Package.Resolution.Reference {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Kind: Swift::String, Swift::Sendable, Swift::Hashable, Swift::CaseIterable {

        case root

        case fileSystem

        case localSourceControl

        case remoteSourceControl

        case registry
    }
}
