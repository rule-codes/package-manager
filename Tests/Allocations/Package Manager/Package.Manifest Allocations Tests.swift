#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import Foundation
    import Git
    import Package
    import Package_Manager
    import Package_Manager_Model
    import Path
    import Process
    import Testing

    extension Allocations {
        private static let nowhere = File.Directory("a" as File.Path)

        private static let declared = #".package(url: "https://github.com/rule-codes/byte.git", branch: "main")"#

        private static func url() throws -> Package.Manifest.Dependency.Location {
            try #require(Package.Manifest.Dependency.Location("https://github.com/rule-codes/byte.git"))
        }

        private static func clause() throws -> Package.Manifest.Clause {
            try #require(Package.Manifest.Clause.all(in: declared).first)
        }

        private static func entry(_ address: String) throws -> Package.Manifest.Identity.Conflict.Entry {
            Package.Manifest.Identity.Conflict.Entry(
                url: try #require(Package.Manifest.Dependency.Location(address)),
                document: "Package.swift",
                source: .manifest
            )
        }

        @Test
        func `The values of a dependency clause`() throws {
            let clause = try Self.clause()
            let url = try Self.url()
            Self.record("Package.Manifest.Clause.declared", expected: 0) {
                Benchmark.consume(clause.declared)
            }
            // CEILING: The result is one new string.
            Self.record("Package.Manifest.Clause.replacing(with:)", expected: 1) {
                Benchmark.consume(clause.replacing(with: ".package(path: \"b\")"))
            }
            Self.record("Package.Manifest.Clause.identity(ofURL:)", expected: 0) {
                Benchmark.consume(Package.Manifest.Clause.identity(ofURL: url))
            }
            // CEILING: The address is lowercased and then returned as a new string.
            Self.record("Package.Manifest.Identity.Conflict.canonical(_:)", expected: 2) {
                Benchmark.consume(Package.Manifest.Identity.Conflict.canonical(url))
            }
        }

        @Test
        func `The records of a manifest's dependencies`() throws {
            let url = try Self.url()
            let branch: Git.Branch? = Git.Branch("main")
            let entries = [
                try Self.entry("https://github.com/rule-codes/byte.git"),
                try Self.entry("https://github.com/rule-forks/byte.git"),
            ]
            Self.record("Package.Manifest.Dependency.Repository.init(url:branch:document:)", expected: 0) {
                Benchmark.consume(Package.Manifest.Dependency.Repository(url: url, branch: branch, document: "Package.swift"))
            }
            // CEILING: The identity and the canonical location are each a new string.
            Self.record("Package.Manifest.Identity.Conflict.Entry.init(url:document:source:)", expected: 2) {
                Benchmark.consume(Package.Manifest.Identity.Conflict.Entry(url: url, document: "Package.swift", source: .manifest))
            }
            Self.record("Package.Manifest.Identity.Conflict.Finding.init(identity:entries:disposition:)", expected: 0) {
                Benchmark.consume(Package.Manifest.Identity.Conflict.Finding(identity: "byte", entries: entries, disposition: .fatal))
            }
            // CEILING: The entries are grouped by identity and by location, filtered and sorted, each into new storage.
            Self.record("Package.Manifest.Identity.Conflict.findings(in:)", expected: 12) {
                Benchmark.consume(Package.Manifest.Identity.Conflict.findings(in: entries))
            }
        }

        @Test
        func `A redirection of a dependency declared by its address`() throws {
            let url = try Self.url()
            let path = try Path(validating: "/fixture/byte")
            // CEILING: The clause found, the clause planned and the rewritten source are each a new string.
            Self.record("Package.Manifest.Redirection.redirect(_:dependency:to:)", expected: 3) {
                do { Benchmark.consume(try Package.Manifest.Redirection.redirect(Self.declared, dependency: url, to: path)) } catch {}
            }
        }

        @Test
        func `A catalog keeps what it is given`() throws {
            let evaluation = try JSONDecoder().decode(
                Package.Manifest.Evaluation.self,
                from: Data(#"{"name":"a","toolsVersion":{"_version":"6.3.1"},"dependencies":[]}"#.utf8)
            )
            Self.record("Package.Manager.Catalog.init(manifest:toolchain:evaluation:)", expected: 0) {
                Benchmark.consume(Package.Manager.Catalog(manifest: "a", toolchain: "6.3", evaluation: evaluation))
            }
        }

        @Test
        func `The source of a checked out dependency`() throws {
            let checkout = Package.Resolution.Checkout(
                revision: try Git.Object.ID("9bbec44787745de50bc80ed8191d055ba51ed2b5"),
                pin: .branch("main")
            )
            let dependency = Package.Resolution.Dependency(
                reference: Package.Resolution.Reference(identity: .init("byte"), kind: .fileSystem, location: "/fixture/byte", name: "byte"),
                state: .sourceControlCheckout(checkout),
                subpath: "byte"
            )
            let manager = Package.Manager()
            // CEILING: The checkout's path is joined from the folder, the scratch folder and the subpath.
            Self.record("Package.Manager.Materialized.source(of:at:scratch:)", expected: 3) {
                do { Benchmark.consume(try manager.materialized.source(of: dependency, at: Self.nowhere)) } catch {}
            }
        }

        @Test
        func `The calls that find nothing in an absent directory`() throws {
            let manager = Package.Manager()
            let product = Package.Product.Name(_unchecked: "Byte")
            let retention = Package.Build.Retention(idle: .seconds(60))
            let uses = ["/fixture/byte/.build"]
            let plan = Package.Build.Plan(commands: [], directory: Self.nowhere)
            // CEILING: The path of the manifest asked for is one new string.
            Self.record("Package.Root.init(containing:)", expected: 1) {
                Benchmark.consume(Package.Root(containing: Self.nowhere))
            }
            // CEILING: The path of the build's data folder is made component by component before the folder is found absent.
            Self.record("Package.Build.Plan.init(product:at:scratch:configuration:)", expected: 4) {
                Benchmark.consume(Package.Build.Plan(product: product, at: Self.nowhere))
            }
            Self.record("Package.Build.Plan.replay(changed:product:timeout:)", expected: 0) {
                do { Benchmark.consume(try plan.replay(changed: [], product: product)) } catch {}
            }
            // CEILING: The folder's path and each use are read as text in their portable form, and the folder once more with a slash.
            Self.record("Package.Build.Retention.verdict(of:age:uses:)", expected: 4) {
                Benchmark.consume(retention.verdict(of: Self.nowhere, age: .seconds(1), uses: uses))
            }
            // CEILING: The argument list is built for the launcher and again for the system, and the launch is Process.Spawn.run's, which holds 10 of its own.
            Self.record("Package.Manager.build(product:at:scratch:timeout:configuration:)", expected: 19) {
                do { try manager.build(product: product, at: Self.nowhere) } catch {}
            }
            // CEILING: The argument list is built for the launcher and again for the system, and the launch is Process.Spawn.run's, which holds 10 of its own.
            Self.record("Package.Manager.evaluation(at:timeout:scratch:running:)", expected: 17) {
                do { Benchmark.consume(try manager.evaluation(at: Self.nowhere, running: Process.Spawn.run)) } catch {}
            }
        }
    }
#endif
