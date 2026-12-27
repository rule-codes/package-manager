import Package_Manager_Model
import Testing

@Suite struct `Package.Action Tests` {
    @Test(arguments: [
        (["swift", "build"], Package.Action.build),
        (["/usr/bin/swift", "test", "--filter", "Sample"], .test),
        (["swift-run", "example"], .run),
        (["/toolchain/usr/bin/swift-package", "resolve"], .package),
    ])
    func `an argument list names its action`(_ words: [Swift::String], _ action: Package.Action) {
        #expect(Package.Action(words: words) == action)
    }

    @Test(arguments: [
        [], ["swift"], ["swift", "--version"], ["swift-frontend", "-c"], ["git", "build"], ["swift-buildkit"],
    ])
    func `other words name no action`(_ words: [Swift::String]) {
        #expect(Package.Action(words: words) == nil)
    }
}
