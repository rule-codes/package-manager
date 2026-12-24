extension Package.Manifest {

    public static func isFileName(_ name: Swift::String) -> Swift::Bool {
        if name == "Package.swift" { return true }
        let prefix = "Package@swift-"
        let suffix = ".swift"
        guard name.hasPrefix(prefix), name.hasSuffix(suffix) else { return false }
        let version = name.dropFirst(prefix.count).dropLast(suffix.count)
        return version.split(separator: ".", omittingEmptySubsequences: false).allSatisfy { number in
            !number.isEmpty && number.utf8.allSatisfy { (0x30...0x39).contains($0) }
        }
    }
}
