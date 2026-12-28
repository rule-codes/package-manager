extension Package {

    public struct Command: Swift::Sendable, Swift::Hashable {

        public let subcommand: Swift::String

        public let operands: [Swift::String]

        public init?(words: [Swift::String]) {
            guard let invoked = words.first, Package.Action(words: words) == .package else { return nil }
            let isDriver = invoked == "swift" || invoked.hasSuffix("/swift")

            var subcommand: Swift::String?
            var operands = [Swift::String]()
            var takesValue = false
            for word in words.dropFirst(isDriver ? 2 : 1) {
                if takesValue {
                    takesValue = false
                } else if word.first == "-" {
                    takesValue = Package.Command.valueOptions.contains(word)
                } else if subcommand == nil {
                    subcommand = word
                } else {
                    operands.append(word)
                }
            }
            guard let subcommand else { return nil }
            self.subcommand = subcommand
            self.operands = operands
        }
    }
}

extension Package.Command {

    public var movesNamedPin: Swift::Bool {
        (subcommand == "update" || subcommand == "resolve") && !operands.isEmpty
    }

    private static let valueOptions: Swift::Set<Swift::String> = [
        "--arch",
        "--branch",
        "--build-path",
        "--build-system",
        "--cache-path",
        "--config-path",
        "--configuration",
        "--default-registry-url",
        "--destination",
        "--experimental-codesize-profile-output-dir",
        "--experimental-lto-mode",
        "--experimental-prebuilts-download-url",
        "--experimental-prebuilts-root-cert",
        "--experimental-swift-sdk",
        "--experimental-swift-sdks-path",
        "--experimental-test-entry-point-path",
        "--experimental-trace-events-file",
        "--explicit-target-dependency-import-check",
        "--jobs",
        "--manifest-cache",
        "--multiroot-data-file",
        "--netrc-file",
        "--package-manager-resources-directory",
        "--package-path",
        "--pkg-config-path",
        "--resolver-fingerprint-checking",
        "--resolver-signing-entity-checking",
        "--revision",
        "--sanitize",
        "--scratch-path",
        "--sdk",
        "--security-path",
        "--swift-sdk",
        "--swift-sdks-path",
        "--toolchain",
        "--toolset",
        "--traits",
        "--triple",
        "--version",
        "-Xbuild-tools-swiftc",
        "-Xcc",
        "-Xcxx",
        "-Xlinker",
        "-Xmanifest",
        "-Xswiftc",
        "-Xxcbuild",
        "-c",
        "-debug-info-format",
        "-j",
    ]
}
