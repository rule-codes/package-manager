import Git
import Package_Manager
import Package_Manager_Model
import Testing

enum `Package.Resolved Tests` {}

extension `Package.Resolved Tests` {
    @Suite
    struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

extension `Package.Resolved Tests`.Test.Unit {
    private static let versionOne = """
        {
          "object": {
            "pins": [
              {
                "package": "swift-argument-parser",
                "repositoryURL": "https://github.com/apple/swift-argument-parser.git",
                "state": {
                  "branch": null,
                  "revision": "fee6933f37fde9a5e12a1e4aeaa93fe60116ff2a",
                  "version": "1.2.2"
                }
              }
            ]
          },
          "version": 1
        }
        """

    private static let versionTwoFile = """
        {
          "originHash" : "x",
          "pins" : [
            {
              "identity" : "swift-argument-parser",
              "kind" : "remoteSourceControl",
              "location" : "https://github.com/apple/swift-argument-parser.git",
              "state" : {
                "revision" : "fee6933f37fde9a5e12a1e4aeaa93fe60116ff2a",
                "version" : "1.2.2"
              }
            }
          ],
          "version" : 2
        }
        """

    private static let versionThree = """
        {
          "originHash" : "0f5ab6a0b5e0b0a0e1c8d9f1c3a7b2d4e6f8a0c2e4b6d8f0a2c4e6b8d0f2a4c6",
          "pins" : [
            {
              "identity" : "json",
              "kind" : "remoteSourceControl",
              "location" : "https://github.com/rule-codes/json",
              "state" : {
                "branch" : "main",
                "revision" : "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
              }
            },
            {
              "identity" : "swift-syntax",
              "kind" : "remoteSourceControl",
              "location" : "https://github.com/swiftlang/swift-syntax.git",
              "state" : {
                "revision" : "0123456789abcdef0123456789abcdef01234567",
                "version" : "601.0.1-prerelease"
              }
            },
            {
              "identity" : "pinned",
              "kind" : "remoteSourceControl",
              "location" : "https://example.com/pinned.git",
              "state" : {
                "revision" : "89abcdef0123456789abcdef0123456789abcdef"
              }
            }
          ],
          "version" : 3
        }
        """

    @Test
    func `a version 2 file is read`() throws {
        let resolved = try Package.Resolved(parsing: Self.versionTwoFile)
        #expect(resolved.version == 2)
        let pin = try #require(resolved.pin(for: "swift-argument-parser"))
        #expect(pin.kind == .remoteSourceControl)
        #expect(pin.location == "https://github.com/apple/swift-argument-parser.git")
        #expect(pin.state.revision.rawValue == "fee6933f37fde9a5e12a1e4aeaa93fe60116ff2a")
        #expect(pin.state.origin == .version(.init(major: 1, minor: 2, patch: 2)))
    }

    @Test
    func `a version 3 file is read with branch, version and bare revision states`() throws {
        let resolved = try Package.Resolved(parsing: Self.versionThree)
        #expect(resolved.version == 3)
        #expect(resolved.pins.map(\.identity.underlying) == ["json", "swift-syntax", "pinned"])
        #expect(resolved.pins[0].state.origin == .branch("main"))
        #expect(resolved.pins[0].state.revision.rawValue == "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678")
        #expect(resolved.pins[1].state.origin != nil)
        #expect(resolved.pins[2].state.origin == nil)
        #expect(resolved.pin(for: "absent") == nil)
    }

    @Test
    func `a version 1 file is refused`() {
        #expect(throws: Package.Resolved.Error.version(1)) {
            _ = try Package.Resolved(parsing: Self.versionOne)
        }
    }
}

extension `Package.Resolved Tests`.Test.`Edge Case` {

    @Test
    func `text that is not JSON is refused`() {
        #expect(throws: Package.Resolved.Error.syntax) {
            _ = try Package.Resolved(parsing: "not json")
        }
    }

    @Test
    func `a pin without a revision is refused and named`() {
        let text = """
            {"pins":[{"identity":"a","kind":"remoteSourceControl","location":"l","state":{"branch":"main"}}],"version":3}
            """
        #expect(throws: Package.Resolved.Error.pin(identity: "a")) {
            _ = try Package.Resolved(parsing: text)
        }
    }

    @Test
    func `a file without pins is refused`() {
        #expect(throws: Package.Resolved.Error.missing(key: "pins")) {
            _ = try Package.Resolved(parsing: #"{"version":3}"#)
        }
    }
}
