// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "package-manager",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "Package Manager", targets: ["Package Manager"]),
        .library(name: "Package Manager Model", targets: ["Package Manager Model"]),
        .library(name: "Package Manager Syntax", targets: ["Package Manager Syntax"]),
    ],
    traits: [
        .trait(
            name: "SwiftSyntax",
            description: "Package Manager Syntax: what a Package.swift declares, read by its syntax without running it. Takes swift-syntax."
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/rule-codes/nist-fips-180",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/package", branch: "main"),
        .package(url: "https://github.com/rule-codes/package-registry", branch: "main"),
        .package(url: "https://github.com/rule-codes/version", branch: "main", traits: ["Parser", "Bytes"]),
        .package(url: "https://github.com/rule-codes/uri", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-3986", branch: "main"),
        .package(url: "https://github.com/rule-codes/file-system", branch: "main"),
        .package(url: "https://github.com/rule-codes/git", branch: "main"),
        .package(url: "https://github.com/rule-codes/json", branch: "main"),
        .package(url: "https://github.com/rule-codes/process", branch: "main"),
        .package(url: "https://github.com/rule-codes/path", branch: "main"),
        .package(url: "https://github.com/rule-codes/messagepack", branch: "main"),
        .package(url: "https://github.com/swiftlang/swift-syntax.git", "604.0.0"..<"605.0.0"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
    ],
    targets: [
        .target(
            name: "Package Manager Model",
            dependencies: [
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Git", package: "git"),
                .product(name: "Package", package: "package"),
                .product(name: "Package Registry", package: "package-registry"),
                .product(name: "Path", package: "path"),
                .product(name: "Version", package: "version"),
                .product(name: "URI", package: "uri"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "Product Macro", package: "product"),
            ]
        ),
        .testTarget(
            name: "Package Manager Model Tests",
            dependencies: [
                .product(name: "Git", package: "git"),
                .target(name: "Package Manager Model"),
                .product(name: "Package Registry", package: "package-registry"),
                .product(name: "Path", package: "path"),
                .product(name: "URI", package: "uri"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
            ]
        ),
        .target(
            name: "Package Manager",
            dependencies: [
                .product(name: "NIST FIPS 180", package: "nist-fips-180"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Git", package: "git"),
                .product(name: "Package", package: "package"),
                .target(name: "Package Manager Model"),
                .product(name: "Package Registry", package: "package-registry"),
                .product(name: "URI", package: "uri"),
                .product(name: "IETF RFC 3986", package: "ietf-rfc-3986"),
                .product(name: "File System", package: "file-system"),
                .product(name: "JSON", package: "json"),
                .product(name: "JSON Standard Library Integration", package: "json"),
                .product(name: "Process", package: "process"),
                .product(name: "Path", package: "path"),
                .product(name: "MessagePack", package: "messagepack"),
            ]
        ),
        .testTarget(
            name: "Package Manager Tests",
            dependencies: [
                .product(name: "Git", package: "git"),
                .product(name: "Package", package: "package"),
                .target(name: "Package Manager"),
                .target(name: "Package Manager Model"),
                .product(name: "Package Registry", package: "package-registry"),
                .product(name: "File System Test Support", package: "file-system"),
                .product(name: "File System", package: "file-system"),
                .product(name: "Path", package: "path"),
                .product(name: "MessagePack", package: "messagepack"),
                .product(name: "Process", package: "process"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Package Manager Syntax",
            dependencies: [
                .product(name: "Git", package: "git", condition: .when(traits: ["SwiftSyntax"])),
                .target(name: "Package Manager Model"),
                .product(name: "Package Registry", package: "package-registry", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "Path", package: "path", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
            ]
        ),
        .testTarget(
            name: "Package Manager Syntax Tests",
            dependencies: [
                .product(name: "Git", package: "git"),
                .target(name: "Package Manager Syntax"),
                .product(name: "Package Registry", package: "package-registry"),
                .product(name: "Path", package: "path"),
                .product(name: "SwiftParser", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
                .product(name: "SwiftSyntax", package: "swift-syntax", condition: .when(traits: ["SwiftSyntax"])),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
