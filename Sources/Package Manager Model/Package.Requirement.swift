public import Git
extension Package {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Requirement: Swift::Sendable, Swift::Hashable {

        case from(Version.Semantic)

        case upToNextMajor(from: Version.Semantic)

        case upToNextMinor(from: Version.Semantic)

        case range(Version.Range<Version.Semantic>)

        case exact(Version.Semantic)

        case branch(Git.Branch)

        case revision(Git.Object.ID)
    }
}
