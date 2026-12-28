#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import Git
    import Package
    import Package_Manager_Model
    import Path
    import Testing
    import URI
    import Version

    extension Allocations {
        private static let probe = CodingUserInfoKey(rawValue: "probe")

        private struct Read: Decodable {
            init(from decoder: any Decoder) throws {
                guard let key = Allocations.probe, let run = decoder.userInfo[key] as? @Sendable (any Decoder) throws -> Void else { return }
                try run(decoder)
            }
        }

        private struct Write: Encodable {
            func encode(to encoder: any Encoder) throws {
                guard let key = Allocations.probe, let run = encoder.userInfo[key] as? @Sendable (any Encoder) throws -> Void else { return }
                try run(encoder)
            }
        }

        private static func decoding<Value: Decodable>(_: Value.Type, _ call: String, expected: UInt, from json: String) throws {
            let decoder = JSONDecoder()
            let run: @Sendable (any Decoder) throws -> Void = { decoder in
                _ = try Value(from: decoder)
                Self.record(call, expected: expected) {
                    do { Benchmark.consume(try Value(from: decoder)) } catch {}
                }
            }
            decoder.userInfo[try #require(Self.probe)] = run
            _ = try decoder.decode(Read.self, from: Data(json.utf8))
        }

        private static func encoding<Value: Encodable & Sendable>(_ value: Value, _ call: String, expected: UInt) throws {
            let encoder = JSONEncoder()
            let run: @Sendable (any Encoder) throws -> Void = { encoder in
                try value.encode(to: encoder)
                Self.record(call, expected: expected) {
                    do { try value.encode(to: encoder) } catch {}
                }
            }
            encoder.userInfo[try #require(Self.probe)] = run
            _ = try encoder.encode(Write())
        }

        private static func value<Value: Decodable>(_: Value.Type, from json: String) throws -> Value {
            try JSONDecoder().decode(Value.self, from: Data(json.utf8))
        }

        private static let revision = "9bbec44787745de50bc80ed8191d055ba51ed2b5"

        private static let identity = #"{"scope":"apple","name":"example"}"#

        private static let requirement = #"{"kind":"branch","branch":"main"}"#

        private static let source = #"{"kind":"url","url":"https://github.com/rule-codes/byte.git","requirement":{"kind":"branch","branch":"main"}}"#

        private static let dependency =
            #"{"source":{"kind":"url","url":"https://github.com/rule-codes/byte.git","requirement":{"kind":"branch","branch":"main"}},"name":"byte","products":["Byte"],"traits":[]}"#

        private static let evaluated =
            #"{"fileSystem":[{"identity":"graph","path":"/fixture/graph","productFilter":null,"traits":[{"name":"default"}]}]}"#

        private static let manifest =
            #"{"name":"a","toolsVersion":{"_version":"6.3.1"},"dependencies":[],"products":[],"targets":[],"platforms":[]}"#

        private static let condition = #"{"platformNames":["linux"],"traits":["A"]}"#

        private static let kind = #"{"library":["automatic"]}"#

        private static let product = #"{"name":"Byte","type":{"library":["automatic"]},"targets":["Byte"]}"#

        private static let edge = #"{"byName":["Byte",null]}"#

        private static let target = #"{"name":"Byte","type":"regular","dependencies":[{"byName":["Byte",null]}]}"#

        private static let deployment = #"{"platformName":"macos","version":"26.0","options":[]}"#

        private static let reference = #"{"identity":"byte","kind":"fileSystem","location":"/fixture/byte","name":"byte"}"#

        private static let checkout = #"{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","branch":"main"}"#

        private static let record =
            #"{"packageRef":{"identity":"byte","kind":"fileSystem","location":"/fixture/byte","name":"byte"},"state":{"name":"sourceControlCheckout","checkoutState":{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","branch":"main"}},"subpath":"byte","basedOn":null}"#

        private static func checkedOut() throws -> Package.Resolution.Checkout {
            Package.Resolution.Checkout(revision: try Git.Object.ID(revision), pin: .branch("main"))
        }

        private static func referred() -> Package.Resolution.Reference {
            Package.Resolution.Reference(identity: .init("byte"), kind: .fileSystem, location: "/fixture/byte", name: "byte")
        }

        @Test(.timeLimit(.minutes(1)))
        func `The decoding initializers of the manifest's records`() throws {
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Dependency.self, "Package.Dependency.init(from:)", expected: 21, from: Self.dependency)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Dependency.Evaluation.self, "Package.Dependency.Evaluation.init(from:)", expected: 20, from: Self.evaluated)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Dependency.Source.self, "Package.Dependency.Source.init(from:)", expected: 10, from: Self.source)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Identity.self, "Package.Identity.init(from:)", expected: 2, from: Self.identity)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.self, "Package.Manifest.init(from:)", expected: 14, from: Self.manifest)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Condition.self, "Package.Manifest.Condition.init(from:)", expected: 12, from: Self.condition)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Evaluation.self, "Package.Manifest.Evaluation.init(from:)", expected: 14, from: Self.manifest)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Product.self, "Package.Manifest.Product.init(from:)", expected: 16, from: Self.product)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Product.Kind.self, "Package.Manifest.Product.Kind.init(from:)", expected: 7, from: Self.kind)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Target.self, "Package.Manifest.Target.init(from:)", expected: 18, from: Self.target)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Target.Dependency.self, "Package.Manifest.Target.Dependency.init(from:)", expected: 4, from: Self.edge)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Manifest.Trait.self, "Package.Manifest.Trait.init(from:)", expected: 2, from: #"{"name":"a"}"#)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Platform.Deployment.self, "Package.Platform.Deployment.init(from:)", expected: 3, from: Self.deployment)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Requirement.self, "Package.Requirement.init(from:)", expected: 3, from: Self.requirement)
        }

        @Test
        func `The decoding initializers of the resolution's records`() throws {
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(
                Package.Resolution.self,
                "Package.Resolution.init(from:)",
                expected: 7,
                from: #"{"version":7,"object":{"dependencies":[]}}"#
            )
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Resolution.Checkout.self, "Package.Resolution.Checkout.init(from:)", expected: 3, from: Self.checkout)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Resolution.Dependency.self, "Package.Resolution.Dependency.init(from:)", expected: 14, from: Self.record)
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(
                Package.Resolution.Dependency.Superseded.self,
                "Package.Resolution.Dependency.Superseded.init(from:)",
                expected: 14,
                from: Self.record
            )
            // CEILING: Reading the keyed container and the values it decodes allocates what the record holds.
            try Self.decoding(Package.Resolution.Reference.self, "Package.Resolution.Reference.init(from:)", expected: 3, from: Self.reference)
        }

        @Test(.timeLimit(.minutes(1)))
        func `The encoding methods of the manifest's records`() throws {
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Dependency.self, from: Self.dependency), "Package.Dependency.encode(to:)", expected: 17)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Dependency.Source.self, from: Self.source), "Package.Dependency.Source.encode(to:)", expected: 7)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Identity.self, from: Self.identity), "Package.Identity.encode(to:)", expected: 1)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Manifest.self, from: Self.manifest), "Package.Manifest.encode(to:)", expected: 14)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Manifest.Condition.self, from: Self.condition), "Package.Manifest.Condition.encode(to:)", expected: 2)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Manifest.Product.self, from: Self.product), "Package.Manifest.Product.encode(to:)", expected: 11)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Manifest.Product.Kind.self, from: Self.kind), "Package.Manifest.Product.Kind.encode(to:)", expected: 6)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Manifest.Target.self, from: Self.target), "Package.Manifest.Target.encode(to:)", expected: 14)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(
                try Self.value(Package.Manifest.Target.Dependency.self, from: Self.edge),
                "Package.Manifest.Target.Dependency.encode(to:)",
                expected: 2
            )
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Platform.Deployment.self, from: Self.deployment), "Package.Platform.Deployment.encode(to:)", expected: 1)
            // CEILING: Encoding makes the containers, keys and values that are handed to the encoder.
            try Self.encoding(try Self.value(Package.Requirement.self, from: Self.requirement), "Package.Requirement.encode(to:)", expected: 1)
        }

        @Test
        func `A command that updates a named pin`() throws {
            let command = try #require(Package.Command(words: ["swift", "package", "update", "byte"]))
            Self.record("Package.Command.movesNamedPin", expected: 0) {
                Benchmark.consume(command.movesNamedPin)
            }
        }

        @Test
        func `The sources of a dependency made from a version`() throws {
            let url = try URI("https://github.com/rule-codes/byte.git")
            let identity = Package.Identity(scope: "apple", name: "example")
            let version = Version.Semantic(major: 1, minor: 0, patch: 0)
            let next = Version.Semantic(major: 2, minor: 0, patch: 0)
            let revision = try Git.Object.ID(Self.revision)
            Self.record("Package.Dependency.Source.url(_:from:)", expected: 0) {
                Benchmark.consume(Package.Dependency.Source.url(url, from: version))
            }
            Self.record("Package.Dependency.Source.url(_:exact:)", expected: 0) {
                Benchmark.consume(Package.Dependency.Source.url(url, exact: version))
            }
            Self.record("Package.Dependency.Source.url(_:revision:)", expected: 0) {
                Benchmark.consume(Package.Dependency.Source.url(url, revision: revision))
            }
            Self.record("Package.Dependency.Source.registry(_:from:)", expected: 0) {
                Benchmark.consume(Package.Dependency.Source.registry(identity, from: version))
            }
            Self.record("Package.Dependency.Source.registry(_:exact:)", expected: 0) {
                Benchmark.consume(Package.Dependency.Source.registry(identity, exact: version))
            }
            Self.record("..<(_:_:)", expected: 0) {
                Benchmark.consume(version..<next)
            }
        }

        @Test
        func `A dependency and a deployment keep what they are given`() throws {
            let source = try Self.value(Package.Dependency.Source.self, from: Self.source)
            let name = Package.Name(_unchecked: "byte")
            let products = [Package.Product.Name(_unchecked: "Byte")]
            let version = Version.Tools(major: 26, minor: 0)
            Self.record("Package.Dependency.init(source:name:products:traits:)", expected: 0) {
                Benchmark.consume(Package.Dependency(source: source, name: name, products: products))
            }
            Self.record("Package.Platform.Deployment.init(platform:version:)", expected: 0) {
                Benchmark.consume(Package.Platform.Deployment(platform: .macOS, version: version))
            }
        }

        @Test
        func `The records of a resolved checkout keep what they are given`() throws {
            let revision = try Git.Object.ID(Self.revision)
            let checkout = try Self.checkedOut()
            let reference = Self.referred()
            let subpath = "byte"
            Self.record("Package.Resolution.Checkout.init(revision:pin:)", expected: 0) {
                Benchmark.consume(Package.Resolution.Checkout(revision: revision, pin: .branch("main")))
            }
            Self.record("Package.Resolution.Dependency.Superseded.init(reference:checkout:subpath:)", expected: 0) {
                Benchmark.consume(Package.Resolution.Dependency.Superseded(reference: reference, checkout: checkout, subpath: subpath))
            }
            Self.record("Package.Resolution.Dependency.init(reference:state:subpath:)", expected: 0) {
                Benchmark.consume(Package.Resolution.Dependency(reference: reference, state: .sourceControlCheckout(checkout), subpath: subpath))
            }
            Self.record("Package.Resolved.Pin.State.init(revision:origin:)", expected: 0) {
                Benchmark.consume(Package.Resolved.Pin.State(revision: revision))
            }
            let state = Package.Resolved.Pin.State(revision: revision)
            Self.record("Package.Resolved.Pin.init(identity:location:kind:state:)", expected: 0) {
                Benchmark.consume(Package.Resolved.Pin(identity: reference.identity, location: reference.location, kind: .fileSystem, state: state))
            }
        }

        @Test
        func `The values of a managed dependency's state`() throws {
            let checkout = try Self.checkedOut()
            let superseded = Package.Resolution.Dependency.Superseded(reference: Self.referred(), checkout: checkout, subpath: "byte")
            let checked = Package.Resolution.Dependency.State.sourceControlCheckout(checkout)
            let edited = Package.Resolution.Dependency.State.edited(path: try Path(validating: "/fixture/byte"), basedOn: superseded)
            let dependency = Package.Resolution.Dependency(reference: Self.referred(), state: checked, subpath: "byte")
            Self.record("Package.Resolution.Dependency.State.checkout", expected: 0) {
                Benchmark.consume(checked.checkout)
            }
            Self.record("Package.Resolution.Dependency.State.path", expected: 0) {
                Benchmark.consume(edited.path)
            }
            Self.record("Package.Resolution.Dependency.State.superseded", expected: 0) {
                Benchmark.consume(edited.superseded)
            }
            Self.record("Package.Resolution.Dependency.revision", expected: 0) {
                Benchmark.consume(dependency.revision)
            }
        }
    }
#endif
