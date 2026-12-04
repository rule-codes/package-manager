extension Package.Platform {

    /// A platform a package supports and the oldest version of it the package deploys to: one entry of a manifest's
    /// `platforms:`, as SwiftPM's `SupportedPlatform`.
    public struct Deployment: Swift::Sendable, Swift::Hashable {

        public let platform: Package.Platform

        public let version: Version.Tools

        public init(platform: Package.Platform, version: Version.Tools) {
            self.platform = platform
            self.version = version
        }
    }
}

extension Package {

    @available(*, deprecated, renamed: "Package.Platform.Deployment")
    public typealias SupportedPlatform = Package.Platform.Deployment
}
