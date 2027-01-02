#if SwiftSyntax
    internal import Path

    extension Package.Manifest.Published {
        struct Folder: Swift::Hashable {
            let parts: [Swift::Substring]
            let stays: Swift::Bool
        }
    }

    extension Package.Manifest.Published.Folder {
        static func parts(of path: Path::Path) -> [Swift::Substring] {
            path.string.split(separator: "/").filter { $0 != "." }
        }
    }
#endif
