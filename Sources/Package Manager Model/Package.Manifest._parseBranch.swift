internal import Git

extension Package.Manifest {

    internal static func _parseBranch(
        _ string: Swift::String
    ) throws(DecodingError) -> Git.Branch {
        do throws(Git.Branch.Error) {
            return try Git.Branch(string)
        } catch {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "Invalid branch name '\(string)'")
            )
        }
    }

    internal static func _parseObject(
        _ string: Swift::String
    ) throws(DecodingError) -> Git.Object.ID {
        do throws(Git.Object.ID.Error) {
            return try Git.Object.ID(string)
        } catch {
            throw DecodingError.dataCorrupted(
                DecodingError.Context(codingPath: [], debugDescription: "Invalid object id '\(string)'")
            )
        }
    }
}
