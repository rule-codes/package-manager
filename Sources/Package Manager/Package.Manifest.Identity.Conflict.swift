private import JSON
public import Package_Manager_Model
private import Package_Registry

extension Package.Manifest.Identity {

    public enum Conflict {}
}

extension Package.Manifest.Identity.Conflict {

    public static func isRootManifest(_ name: Swift.String) -> Swift.Bool {
        Package.Registry.Manifest.Filename(name) != nil
    }

    public static func entries(
        in manifest: Swift.String,
        document: Swift.String
    ) -> [Entry] {
        let code = Package.Manifest.Source.code(in: manifest)
        return Package.Manifest.Clause.all(in: code).compactMap { clause in
            clause.declared.url.map {
                Entry(url: $0, document: document, source: .manifest)
            }
        }
    }

    public static func findings(in entries: [Entry]) -> [Finding] {
        let grouped = Swift.Dictionary(grouping: entries, by: \.identity)
        return grouped.sorted { $0.key < $1.key }.compactMap { identity, observed in
            let locations = Swift.Dictionary(grouping: observed, by: \.location)
            guard locations.count > 1 else { return nil }
            let manifestLocations = locations.values.filter { entries in
                entries.contains { $0.source == .manifest }
            }
            let disposition: Disposition = manifestLocations.count > 1 ? .fatal : .stalePin
            let ordered = observed.sorted {
                ($0.location, $0.document) < ($1.location, $1.document)
            }
            return Finding(identity: identity, entries: ordered, disposition: disposition)
        }
    }

    public static func canonical(_ url: Package.Manifest.Dependency.Location) -> Swift.String {
        let slash = Swift.UInt8(ascii: "/" as Swift.Unicode.Scalar)
        let colon = Swift.UInt8(ascii: ":" as Swift.Unicode.Scalar)
        var location = Swift.Substring(url.text.lowercased()).utf8

        if let scheme = location.firstIndex(of: colon),
            case let rest = location[location.index(after: scheme)...], rest.starts(with: "//".utf8)
        {
            location = rest.dropFirst(2)
        } else if let at = location.firstIndex(of: Swift.UInt8(ascii: "@" as Swift.Unicode.Scalar)),
            case let address = location[location.index(after: at)...],
            let end = address.firstIndex(of: colon)
        {
            let host = Swift.Substring(address[..<end])
            let path = Swift.Substring(address[address.index(after: end)...])
            location = Swift.Substring("\(host)/\(path)").utf8
        }

        while location.last == slash { location = location.dropLast() }
        if location.suffix(4).elementsEqual(".git".utf8) { location = location.dropLast(4) }
        return Swift.String(Swift.Substring(location))
    }
}

extension Package.Manifest.Identity.Conflict {

    public static func entries(
        inResolved source: Swift.String,
        document: Swift.String = "Package.resolved"
    ) throws(Error) -> [Entry] {
        let json: JSON
        do throws(JSON.Error) {
            json = try JSON.parse(source)
        } catch {
            throw .resolved(document: document)
        }
        if let pins = json["pins"].array {
            return pins.compactMap { pin in
                Package.Manifest.Dependency.Location(Swift.String(pin["location"])).map {
                    Entry(url: $0, document: document, source: .pin)
                }
            }
        }
        if let pins = json["object"]["pins"].array {
            return pins.compactMap { pin in
                Package.Manifest.Dependency.Location(Swift.String(pin["repositoryURL"])).map {
                    Entry(url: $0, document: document, source: .pin)
                }
            }
        }
        throw .resolved(document: document)
    }
}
