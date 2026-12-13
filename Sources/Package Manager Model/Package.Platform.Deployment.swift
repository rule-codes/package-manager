extension Package.Platform {

    @frozen public struct Deployment: Swift::Sendable, Swift::Hashable {

        public let platform: Package.Platform

        public let version: Version.Tools

        public init(platform: Package.Platform, version: Version.Tools) {
            self.platform = platform
            self.version = version
        }
    }
}
