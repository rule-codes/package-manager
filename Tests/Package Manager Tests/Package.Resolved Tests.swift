import File_System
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

    private static func pin(
        _ identity: Swift.String,
        at location: Swift.String,
        revision: Swift.String,
        origin: Package.Resolution.Checkout.Pin? = nil
    ) throws -> Package.Resolved.Pin {
        .init(
            identity: .init(identity),
            location: location,
            kind: .remoteSourceControl,
            state: .init(revision: try Git.Object.ID(revision), origin: origin)
        )
    }

    private static func resolved(fixture name: Swift.String) throws -> Package.Resolved {
        let directory = try absolute(fixture: "Resolved")
        let file = File(File.Path("\(directory.path.string)/\(name)"))
        let bytes = try file.read.full { span in
            var storage = [Swift.UInt8]()
            storage.reserveCapacity(span.count)
            for index in span.indices {
                storage.append(span[index].bitPattern)
            }
            return storage
        }
        return try Package.Resolved(parsing: Swift.String(decoding: bytes, as: UTF8.self))
    }

    @Test
    func `the version 2 file of swiftlang/swift-docc at f7b4a068c9de0dd9c94011d51c71b9b5718140bf is read`() throws {
        let resolved = try Self.resolved(fixture: "Version 2.resolved")
        let pins = try [
            Self.pin(
                "swift-argument-parser",
                at: "https://github.com/apple/swift-argument-parser",
                revision: "0fbc8848e389af3bb55c182bc19ca9d5dc2f255b",
                origin: .version(.init(major: 1, minor: 4, patch: 0))
            ),
            Self.pin(
                "swift-atomics",
                at: "https://github.com/apple/swift-atomics.git",
                revision: "cd142fd2f64be2100422d658e7411e39489da985",
                origin: .version(.init(major: 1, minor: 2, patch: 0))
            ),
            Self.pin(
                "swift-cmark",
                at: "https://github.com/swiftlang/swift-cmark.git",
                revision: "2c47322cb32cbed555f13bf5cbfaa488cc30a785",
                origin: .branch("gfm")
            ),
            Self.pin(
                "swift-collections",
                at: "https://github.com/apple/swift-collections.git",
                revision: "3d2dc41a01f9e49d84f0a3925fb858bed64f702d",
                origin: .version(.init(major: 1, minor: 1, patch: 2))
            ),
            Self.pin(
                "swift-crypto",
                at: "https://github.com/apple/swift-crypto.git",
                revision: "60f13f60c4d093691934dc6cfdf5f508ada1f894",
                origin: .version(.init(major: 2, minor: 6, patch: 0))
            ),
            Self.pin(
                "swift-docc-plugin",
                at: "https://github.com/apple/swift-docc-plugin",
                revision: "26ac5758409154cc448d7ab82389c520fa8a8247",
                origin: .version(.init(major: 1, minor: 3, patch: 0))
            ),
            Self.pin(
                "swift-docc-symbolkit",
                at: "https://github.com/apple/swift-docc-symbolkit",
                revision: "96bce1cfad4f4d7e265c1eb46729ebf8a7695f4b",
                origin: .branch("main")
            ),
            Self.pin(
                "swift-lmdb",
                at: "https://github.com/apple/swift-lmdb.git",
                revision: "c42582487fe84f72a4d417dd2d8493757bd4d072",
                origin: .branch("main")
            ),
            Self.pin(
                "swift-markdown",
                at: "https://github.com/apple/swift-markdown.git",
                revision: "d21714073e0d16ba78eebdf36724863afc36871d",
                origin: .branch("main")
            ),
            Self.pin(
                "swift-nio",
                at: "https://github.com/apple/swift-nio.git",
                revision: "fc79798d5a150d61361a27ce0c51169b889e23de",
                origin: .version(.init(major: 2, minor: 68, patch: 0))
            ),
            Self.pin(
                "swift-system",
                at: "https://github.com/apple/swift-system.git",
                revision: "6a9e38e7bd22a3b8ba80bddf395623cf68f57807",
                origin: .version(.init(major: 1, minor: 3, patch: 1))
            ),
        ]
        #expect(resolved.version == 2)
        #expect(resolved.pins == pins)
    }

    @Test
    func `the version 3 file written by Swift 6.4.4 is read`() throws {
        let resolved = try Self.resolved(fixture: "Version 3.resolved")
        let pins = try [
            Self.pin(
                "swift-argument-parser",
                at: "https://github.com/apple/swift-argument-parser.git",
                revision: "6a52f3251125d74daf04fcbd5e6f08a75d074382",
                origin: .version(.init(major: 1, minor: 8, patch: 2))
            ),
            Self.pin(
                "swift-collections",
                at: "https://github.com/apple/swift-collections.git",
                revision: "94cf62b3ba8d4bed62680a282d4c25f9c63c2efb"
            ),
            Self.pin(
                "swift-log",
                at: "https://github.com/apple/swift-log.git",
                revision: "acdb8eccda14f4f882d57983b1db6a18377d1519",
                origin: .branch("main")
            ),
            Self.pin(
                "swift-syntax",
                at: "https://github.com/swiftlang/swift-syntax.git",
                revision: "50f05be65f674bfa5f0cf6652dc5e020b7b9942d",
                origin: .version(
                    .init(major: 605, minor: 0, patch: 0, prerelease: [.alphanumeric("prerelease-2026-09-15")])
                )
            ),
        ]
        #expect(resolved.version == 3)
        #expect(resolved.pins == pins)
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

    @Test(arguments: ["[]", "1", #""text""#])
    func `JSON that is no object is refused`(text: Swift.String) {
        #expect(throws: Package.Resolved.Error.syntax) {
            _ = try Package.Resolved(parsing: text)
        }
    }

    @Test
    func `a pin without an identity is refused`() {
        #expect(throws: Package.Resolved.Error.missing(key: "pins.identity")) {
            _ = try Package.Resolved(parsing: #"{"version":3,"pins":[{"location":"l"}]}"#)
        }
    }

    @Test(arguments: [
        #""kind":"remoteSourceControl","state":{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5"}"#,
        #""location":"l","kind":"remoteSourceControl","state":{"revision":"main"}"#,
        #""location":"l","kind":"remoteSourceControl","state":{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","version":"one"}"#,
        #""location":"l","kind":"remoteSourceControl","state":{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","version":"1.0.0 and more"}"#,
    ])
    func `a pin whose location, revision or version does not read is refused and named`(rest: Swift.String) {
        #expect(throws: Package.Resolved.Error.pin(identity: "a")) {
            _ = try Package.Resolved(parsing: #"{"version":3,"pins":[{"identity":"a",\#(rest)}]}"#)
        }
    }
}
