extension Package.SDK {

    @frozen public struct ID: Swift::Sendable, Swift::Hashable, Swift::RawRepresentable {
        public let rawValue: Swift::String

        public init(_ rawValue: Swift::String) throws(Error) {
            guard
                !rawValue.isEmpty,
                !rawValue.contains("/"),
                !rawValue.unicodeScalars.contains(where: { $0.properties.isWhitespace })
            else {
                throw .invalid(rawValue)
            }
            self.rawValue = rawValue
        }

        public init?(rawValue: Swift::String) {
            do throws(Error) {
                try self.init(rawValue)
            } catch {
                return nil
            }
        }
    }
}

extension Package.SDK.ID: Swift::CustomStringConvertible {
    public var description: Swift::String { rawValue }
}
