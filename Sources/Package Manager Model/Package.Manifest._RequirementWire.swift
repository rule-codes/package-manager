internal import Git

extension Package.Manifest {

    internal struct _RequirementWire {
        let exact: [Swift::String]?
        let range: [_RangeBounds]?
        let branch: [Git.Branch]?
        let revision: [Git.Object.ID]?

        init(
            exact: [Swift::String]? = nil,
            range: [_RangeBounds]? = nil,
            branch: [Git.Branch]? = nil,
            revision: [Git.Object.ID]? = nil
        ) {
            self.exact = exact
            self.range = range
            self.branch = branch
            self.revision = revision
        }

        init(from requirement: Package.Requirement) throws(EncodingError) {
            switch requirement {
            case .exact(let version):
                self.init(exact: [version.description])

            case .range(let r):
                guard case .inclusive(let lower) = r.lower,
                    case .exclusive(let upper) = r.upper
                else {
                    throw EncodingError.invalidValue(
                        requirement,
                        EncodingError.Context(
                            codingPath: [],
                            debugDescription:
                                "a manifest range is lower-inclusive and upper-exclusive; unbounded, exclusive lower and inclusive upper bounds are not part of the SwiftPM wire format"
                        )
                    )
                }
                self.init(
                    range: [_RangeBounds(lowerBound: lower.description, upperBound: upper.description)]
                )

            case .branch(let name):
                self.init(branch: [name])

            case .revision(let sha):
                self.init(revision: [sha])

            case .from(let v), .upToNextMajor(from: let v):
                let upper = "\(v.major.underlying + 1).0.0"
                self.init(range: [_RangeBounds(lowerBound: v.description, upperBound: upper)])

            case .upToNextMinor(from: let v):
                let upper = "\(v.major.underlying).\(v.minor.underlying + 1).0"

                self.init(range: [_RangeBounds(lowerBound: v.description, upperBound: upper)])
            }
        }
    }
}

extension Package.Requirement {

    internal init(_ wire: Package.Manifest._RequirementWire) throws(DecodingError) {
        self =
            if let version = wire.exact?.first {
                .exact(try Package.Manifest._parseSemantic(version))
            } else if let bounds = wire.range?.first {
                try Package.Manifest._parseSemantic(bounds.lowerBound)..<Package.Manifest._parseSemantic(bounds.upperBound)
            } else if let name = wire.branch?.first {
                .branch(name)
            } else if let sha = wire.revision?.first {
                .revision(sha)
            } else {
                throw DecodingError.dataCorrupted(
                    DecodingError.Context(
                        codingPath: [],
                        debugDescription: "Requirement matched none of exact/range/branch/revision"
                    )
                )
            }
    }
}

extension Package.Manifest._RequirementWire: Codable {

    private enum CodingKeys: Swift::String, CodingKey {
        case exact
        case range
        case branch
        case revision
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            exact: try container.decodeIfPresent([Swift::String].self, forKey: .exact),
            range: try container.decodeIfPresent([Package.Manifest._RangeBounds].self, forKey: .range),
            branch: try container.decodeIfPresent([Swift::String].self, forKey: .branch)?
                .map(Package.Manifest._parseBranch),
            revision: try container.decodeIfPresent([Swift::String].self, forKey: .revision)?
                .map(Package.Manifest._parseObject)
        )
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(exact, forKey: .exact)
        try container.encodeIfPresent(range, forKey: .range)
        try container.encodeIfPresent(branch?.map(\.description), forKey: .branch)
        try container.encodeIfPresent(revision?.map(\.description), forKey: .revision)
    }
}
