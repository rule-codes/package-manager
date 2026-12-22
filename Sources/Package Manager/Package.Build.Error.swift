public import Package_Manager_Model
public import Process

extension Package.Build {

    // UNFROZEN: a list of failures, which grows as the package does.
    public enum Error: Swift.Error, Equatable {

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

extension Package.Build.Error: Swift.Hashable {}
