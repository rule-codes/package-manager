import Foundation
import IETF_RFC_3986
import Testing
import URI

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test
    func `Platform raw values match dump-package wire tokens (lowercase)`() {
        #expect(Package.Platform.macOS.rawValue == "macos")
        #expect(Package.Platform.iOS.rawValue == "ios")
        #expect(Package.Platform.tvOS.rawValue == "tvos")
        #expect(Package.Platform.watchOS.rawValue == "watchos")
        #expect(Package.Platform.visionOS.rawValue == "visionos")
        #expect(Package.Platform.macCatalyst.rawValue == "maccatalyst")
        #expect(Package.Platform.driverKit.rawValue == "driverkit")
        #expect(Package.Platform.linux.rawValue == "linux")
        #expect(Package.Platform.android.rawValue == "android")
        #expect(Package.Platform.windows.rawValue == "windows")
        #expect(Package.Platform.wasi.rawValue == "wasi")
        #expect(Package.Platform.freeBSD.rawValue == "freebsd")
        #expect(Package.Platform.openBSD.rawValue == "openbsd")
    }
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.`Codable Round-Trip` {
    @Test
    func `Package.Platform.Deployment round-trips through JSON`() throws {
        let supported = Package.Platform.Deployment(platform: .macOS, version: Version.Tools(major: 26, minor: 0))
        let encoded = try JSONEncoder().encode(supported)
        let decoded = try JSONDecoder().decode(Package.Platform.Deployment.self, from: encoded)
        #expect(decoded == supported)

        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let text = Swift::String(decoding: try encoder.encode(supported), as: Swift::UTF8.self)
        #expect(text == #"{"options":[],"platformName":"macos","version":"26.0"}"#)
    }

    @Test
    func `Package.Platform.Deployment decodes dump-package wire shape`() throws {
        let json = """
            {"options": [], "platformName": "macos", "version": "26.0"}
            """
        let data = try #require(json.data(using: .utf8))
        let supported = try JSONDecoder().decode(Package.Platform.Deployment.self, from: data)
        #expect(supported.platform == .macOS)
        #expect(supported.version == Version.Tools(major: 26, minor: 0))
    }

    @Test
    func `Package.Platform.Deployment reads a version with its minor omitted as minor zero`() throws {
        let json = #"{"options": [], "platformName": "macos", "version": "14"}"#
        let supported = try JSONDecoder().decode(Package.Platform.Deployment.self, from: Data(json.utf8))
        #expect(supported.platform == .macOS)
        #expect(supported.version == Version.Tools(major: 14, minor: 0))
    }

    @Test
    func `Package.Platform.Deployment array decodes from dump-package platforms[]`() throws {
        let json = """
            [
              {"options": [], "platformName": "macos", "version": "26.0"},
              {"options": [], "platformName": "ios", "version": "26.0"},
              {"options": [], "platformName": "linux", "version": "1.0"}
            ]
            """
        let data = try #require(json.data(using: .utf8))
        let platforms = try JSONDecoder().decode([Package.Platform.Deployment].self, from: data)
        #expect(platforms.count == 3)
        #expect(platforms[0].platform == .macOS)
        #expect(platforms[1].platform == .iOS)
        #expect(platforms[2].platform == .linux)
    }
}
