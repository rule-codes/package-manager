#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import File_System
    import Package_Manager
    import Package_Manager_Model
    import Testing

    extension Allocations {

        private static let absent = File.Directory("a" as File.Path)

        @Test
        func `A catalog of an absent manifest allocates its path`() {
            let manager = Package.Manager()
            Self.record("Package.Manager.catalog(at:timeout:scratch:)", expected: 1) {
                do { Benchmark.consume(try manager.catalog(at: Self.absent)) } catch {}
            }
        }

        @Test
        func `A cached evaluation of an absent manifest allocates its path`() {
            let manager = Package.Manager()
            let cache: File.Directory? = Self.absent
            Self.record("Package.Manager.evaluation(at:timeout:scratch:cache:)", expected: 1) {
                do { Benchmark.consume(try manager.evaluation(at: Self.absent, cache: cache)) } catch {}
            }
        }

        @Test
        func `An absent resolution allocates a path for each component`() {
            let manager = Package.Manager()
            Self.record("Package.Manager.resolution(at:scratch:)", expected: 2) {
                do { Benchmark.consume(try manager.resolution(at: Self.absent)) } catch {}
            }
        }

        @Test
        func `A build step that cannot start allocates its argument lists`() {
            let step = Package.Build.Step(directory: Self.absent, arguments: ["/a"])
            // CEILING: The call builds the argument list the system reads, and the error carries the arguments.
            Self.record("Package.Build.Step.run(timeout:)", expected: 6) {
                do { try step.run() } catch {}
            }
        }

        @Test
        func `An edit in an absent directory allocates its argument lists`() {
            let manager = Package.Manager()
            // CEILING: The call builds the argument list it gives the launcher and the one the system reads.
            Self.record("Package.Manager.edit(_:path:at:timeout:)", expected: 9) {
                do { try manager.edit("a", path: "a", at: Self.absent) } catch {}
            }
        }

        @Test
        func `An unedit in an absent directory allocates its argument lists`() {
            let manager = Package.Manager()
            // CEILING: The call builds the argument list it gives the launcher and the one the system reads.
            Self.record("Package.Manager.unedit(_:at:changes:timeout:)", expected: 9) {
                do { try manager.unedit("a", at: Self.absent) } catch {}
            }
        }

        @Test
        func `An evaluation of an absent directory allocates its argument lists`() {
            let manager = Package.Manager()
            // CEILING: The call builds the argument list it gives the launcher and the one the system reads.
            Self.record("Package.Manager.evaluation(at:timeout:scratch:)", expected: 9) {
                do { Benchmark.consume(try manager.evaluation(at: Self.absent)) } catch {}
            }
        }

        @Test
        func `A manifest of an absent directory allocates its argument lists`() {
            let manager = Package.Manager()
            // CEILING: The call builds the argument list it gives the launcher and the one the system reads.
            Self.record("Package.Manager.manifest(at:timeout:scratch:)", expected: 9) {
                do { Benchmark.consume(try manager.manifest(at: Self.absent)) } catch {}
            }
        }
    }
#endif
