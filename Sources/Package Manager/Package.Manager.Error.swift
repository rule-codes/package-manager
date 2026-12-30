public import Package_Manager_Model
public import Process

extension Package.Manager {

    // UNFROZEN: a list of failures, which grows as the package does.
    public enum Error: Swift.Error, Equatable {

        case execution(Process.Error)

        case command(termination: Process.Status, stderr: [UInt8])

        case build(termination: Process.Status, stdout: [UInt8], stderr: [UInt8])

        case output

        case manifest

        case state

        case locked(directory: Swift.String)

        case timedOut(directory: Swift.String)

        case manifestUnavailable(directory: Swift.String)

        case manifestChanged(directory: Swift.String)

        case toolchain
    }
}

extension Package.Manager.Error: Swift.Hashable {}
