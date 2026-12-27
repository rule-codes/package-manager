internal import Cardinal
internal import Git
internal import JSON
public import Package_Manager_Model

extension Package.Resolved {

    public static let supportedVersions: ClosedRange<Swift::Int> = 2...3

    // UNFROZEN: a list of failures, which grows as SwiftPM's file does.
    public enum Error: Swift::Error, Equatable {

        case syntax

        case version(Swift::Int?)

        case missing(key: Swift::String)

        case pin(identity: Swift::String)
    }

    public init(parsing text: Swift::String) throws(Package.Resolved.Error) {
        let json: JSON
        do throws(JSON.Error) {
            json = try JSON.parse(text)
        } catch {
            throw .syntax
        }
        guard json.isObject else { throw .syntax }
        let found = Swift::Int(json["version"])
        guard let version = found, Self.supportedVersions.contains(version) else {
            throw .version(found)
        }
        guard let records = json["pins"].array else { throw .missing(key: "pins") }
        var pins: [Package.Resolved.Pin] = []
        pins.reserveCapacity(records.count)
        for record in records {
            pins.append(try Self.pin(record))
        }
        self.init(version: Cardinal(version.magnitude), pins: pins)
    }

    private static func pin(_ record: JSON) throws(Package.Resolved.Error) -> Package.Resolved.Pin {
        guard record["identity"].isString else { throw .missing(key: "pins.identity") }
        let identity = Swift::String(record["identity"])
        guard record["location"].isString else { throw .pin(identity: identity) }
        guard
            record["kind"].isString,
            let kind = Package.Resolution.Reference.Kind(rawValue: Swift::String(record["kind"]))
        else { throw .pin(identity: identity) }
        let state = record["state"]
        guard state["revision"].isString else { throw .pin(identity: identity) }
        let revision: Git.Object.ID
        do throws(Git.Object.ID.Error) {
            revision = try Git.Object.ID(Swift::String(state["revision"]))
        } catch {
            throw .pin(identity: identity)
        }

        var origin: Package.Resolution.Checkout.Pin?
        if state["branch"].isString {
            origin = .branch(Swift::String(state["branch"]))
        } else if state["version"].isString {
            var input = ArraySlice([Byte](utf8: Swift::String(state["version"])))
            let parsed: Version.Semantic?
            do throws(Version.Semantic.Parser.Error) {
                parsed = try Version.Semantic.parser.parse(&input)
            } catch {
                parsed = nil
            }
            guard let parsed, input.isEmpty else { throw .pin(identity: identity) }
            origin = .version(parsed)
        }
        return .init(
            identity: .init(identity),
            location: Swift::String(record["location"]),
            kind: kind,
            state: .init(revision: revision, origin: origin)
        )
    }
}

extension Package.Resolved.Error: Swift.Hashable {}
