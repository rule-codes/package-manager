internal import Process

extension Process.Output {
    internal static func written(_ stream: [UInt8]?) -> [UInt8] {
        guard let stream else { return [] }
        return stream
    }
}
