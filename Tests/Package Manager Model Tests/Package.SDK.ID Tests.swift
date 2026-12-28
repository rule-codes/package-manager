import Testing

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Unit {
    @Test(arguments: ["x86_64-swift-linux-musl", "swift-6.4-RELEASE_static-linux-0.0.1", "wasm32-unknown-wasi"])
    func `Package.SDK.ID accepts an artifact id and prints it back`(text: String) throws {
        #expect(try Package.SDK.ID(text).description == text)
        #expect(Package.SDK.ID(rawValue: text)?.rawValue == text)
    }

    @Test(arguments: ["", "a b", "a/b", "/x", "x\t", "x\n"])
    func `Package.SDK.ID refuses empty text, whitespace and a slash`(text: String) {
        #expect(throws: Package.SDK.ID.Error.invalid(text)) { try Package.SDK.ID(text) }
        #expect(Package.SDK.ID(rawValue: text) == nil)
    }
}
