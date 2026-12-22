public import Package_Manager_Model
public import Path

extension Package.Manifest {

    public enum Redirection {}
}

extension Package.Manifest.Redirection {

    public static func redirect(
        _ source: Swift.String,
        dependency url: Package.Manifest.Dependency.Location,
        to path: Path::Path
    ) throws(Error) -> Rewrite {
        let identity = Package.Manifest.Clause.identity(ofURL: url)
        guard let clause = Package.Manifest.Clause.url(identity: identity, in: source) else {
            throw .dependencyNotDeclaredByURL(identity: identity)
        }
        let planned = Self.clause(path: path)
        return Rewrite(
            source: clause.replacing(with: planned, in: source),
            declared: clause.text,
            planned: planned
        )
    }

    public static func clause(path: Path::Path) -> Swift.String {
        let text = path.string
        var clause = ""
        clause.reserveCapacity(text.utf8.count + 20)
        clause += ".package(path: \""
        for character in text {
            if character == "\\" || character == "\"" { clause.append("\\") }
            clause.append(character)
        }
        clause += "\")"
        return clause
    }

    public static func restore(
        _ source: Swift.String,
        planned: Swift.String,
        declared: Swift.String
    ) throws(Error) -> Swift.String {
        var index = 0
        while let clause = Package.Manifest.Clause.first(in: source, from: index) {
            if clause.text == planned {
                return clause.replacing(with: declared, in: source)
            }
            index = clause.range.upperBound
        }
        throw .composedClauseAbsent(planned: planned)
    }
}
