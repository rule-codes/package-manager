import Foundation
import Git
import Testing

@testable import Package_Manager_Model

extension `Package.Manager.Model Tests`.`Package Manager Model Tests` {
    @Suite struct Wire {}
}

extension `Package.Manager.Model Tests`.`Package Manager Model Tests`.Wire {

    private func decode<Value: Decodable>(_ type: Value.Type, _ json: Swift::String) throws -> Value {
        try JSONDecoder().decode(type, from: Data(json.utf8))
    }

    @Test
    func `a trait without enabled traits enables none`() throws {
        #expect(try decode(Package.Manifest.Trait.self, #"{"name":"Extra"}"#).enabledTraits.isEmpty)
    }

    @Test
    func `a revision requirement keeps its object through the wire form`() throws {
        let requirement = Package.Requirement.revision(try Git.Object.ID("9bbec44787745de50bc80ed8191d055ba51ed2b5"))

        let wire = try Package.Manifest._RequirementWire(from: requirement)
        let read = try JSONDecoder().decode(Package.Manifest._RequirementWire.self, from: try JSONEncoder().encode(wire))

        #expect(try Package.Requirement(read) == requirement)
    }

    @Test
    func `a version that does not parse is refused`() {
        #expect(throws: DecodingError.self) {
            _ = try Package.Manifest._parseSemantic("one")
        }
        #expect(throws: DecodingError.self) {
            _ = try decode(Package.Manifest._ToolsVersionWire.self, #"{"_version":"6.4.0 and more"}"#)
        }
    }

    @Test
    func `a checkout pinned to a version keeps it`() throws {
        let checkout = try decode(
            Package.Resolution.Checkout.self,
            #"{"revision":"9bbec44787745de50bc80ed8191d055ba51ed2b5","version":"1.2.3"}"#
        )

        #expect(checkout.pin == .version(.init(major: 1, minor: 2, patch: 3)))
    }
}
