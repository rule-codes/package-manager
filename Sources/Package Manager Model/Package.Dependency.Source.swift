public import Git
public import Path
public import URI

extension Package.Dependency {

    // UNFROZEN: a list of SwiftPM's kinds, which grows as SwiftPM does.
    public enum Source: Swift::Sendable, Swift::Hashable {

        case path(Path::Path)

        case url(URI, Package.Requirement)

        case registry(Package.Identity, Package.Requirement)
    }
}

extension Package.Dependency.Source {

    @inlinable
    public static func url(
        _ url: URI,
        from version: Version.Semantic
    ) -> Self {
        .url(url, .from(version))
    }

    @inlinable
    public static func url(
        _ url: URI,
        exact version: Version.Semantic
    ) -> Self {
        .url(url, .exact(version))
    }

    @inlinable
    public static func url(
        _ url: URI,
        branch: Git.Branch
    ) -> Self {
        .url(url, .branch(branch))
    }

    @inlinable
    public static func url(
        _ url: URI,
        revision: Git.Object.ID
    ) -> Self {
        .url(url, .revision(revision))
    }

    @inlinable
    public static func registry(
        _ identity: Package.Identity,
        from version: Version.Semantic
    ) -> Self {
        .registry(identity, .from(version))
    }

    @inlinable
    public static func registry(
        _ identity: Package.Identity,
        exact version: Version.Semantic
    ) -> Self {
        .registry(identity, .exact(version))
    }
}
