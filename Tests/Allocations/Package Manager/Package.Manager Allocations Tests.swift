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
    }
#endif
