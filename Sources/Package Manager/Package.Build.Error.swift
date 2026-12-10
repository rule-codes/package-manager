public import Package_Manager_Model
public import Process

extension Package.Build {

    @frozen public enum Error: Swift.Error, Sendable, Equatable {

        case execution(arguments: [Swift.String])

        case timedOut(arguments: [Swift.String])

        case failed(
            arguments: [Swift.String],
            termination: Process.Status,
            stdout: [UInt8],
            stderr: [UInt8]
        )

        case compile(
            module: Swift.String,
            termination: Process.Status,
            stdout: [UInt8],
            stderr: [UInt8]
        )
    }
}
