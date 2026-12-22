extension Package.SDK.ID {
    @frozen public enum Error: Swift::Error, Swift::Equatable {
        case invalid(Swift::String)
    }
}

extension Package.SDK.ID.Error: Swift.Hashable {}
