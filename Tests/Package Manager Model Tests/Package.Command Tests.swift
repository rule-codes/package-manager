import Package_Manager_Model
import Testing

@Suite struct `Package.Command Tests` {
    @Test(arguments: [
        ["swift", "package", "update"],
        ["swift", "package", "update", "--dry-run"],
        ["swift", "package", "--scratch-path", "/tmp/a b", "update"],
        ["swift", "package", "update", "--scratch-path", "/tmp/a b"],
        ["swift", "package", "resolve"],
        ["swift", "package", "resolve", "--scratch-path", "/tmp/build"],
        ["swift", "package", "edit", "alpha"],
        ["swift", "package", "update", "--traits", "Command"],
        ["swift", "package", "update", "--netrc-file", "netrc"],
        ["swift", "package", "update", "--sanitize", "address"],
        ["swift", "package", "update", "--scratch-path=/tmp/build"],
        ["swift", "package", "-Xswiftc", "-suppress-warnings", "update"],
        ["swift", "package", "-c", "release", "resolve"],
        ["swift", "package", "config", "set-mirror"],
    ])
    func `an invocation that names no pin to move passes`(_ words: [Swift::String]) {
        #expect(Package.Command(words: words)?.movesNamedPin == false)
    }

    @Test(arguments: [
        ["swift", "package", "update", "alpha"],
        ["swift", "package", "update", "alpha", "beta"],
        ["swift", "package", "--scratch-path", "/tmp/build", "update", "alpha"],
        ["swift", "package", "update", "--scratch-path", "/tmp/build", "alpha"],
        ["swift", "package", "update", "alpha", "--scratch-path", "/tmp/build"],
        ["swift", "package", "resolve", "alpha", "--version", "1.2.3"],
        ["swift", "package", "resolve", "--revision", "abc123", "alpha"],
        ["swift", "package", "resolve", "--branch=main", "alpha"],
        ["/usr/local/bin/swift", "package", "update", "alpha"],
        ["/usr/local/bin/swift-package", "update", "alpha"],
    ])
    func `updating or resolving a named package moves its pin`(_ words: [Swift::String]) {
        #expect(Package.Command(words: words)?.movesNamedPin == true)
    }

    @Test(arguments: [
        ["swift", "build", "--only-use-versions-from-resolved-file"],
        ["swift", "package"],
        ["git", "package", "update", "alpha"],
    ])
    func `other words are no swift package command`(_ words: [Swift::String]) {
        #expect(Package.Command(words: words) == nil)
    }
}
