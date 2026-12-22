import File_System
import Package_Manager
import Package_Manager_Model
import Path
import Testing

extension `Package.Manager Tests` {

    @Suite
    struct `Build Retention` {
        let retention = Package.Build.Retention(idle: .seconds(3 * 86_400))
        let folder = File.Directory(File.Path("/work/app/.build"))

        @Test func `a folder not built for longer than idle goes`() {
            #expect(retention.verdict(of: folder, age: .seconds(4 * 86_400), uses: []) == .remove)
        }

        @Test func `a folder built within idle stays`() {
            #expect(
                retention.verdict(of: folder, age: .seconds(3_600), uses: [])
                    == .keep(.recent(.seconds(3_600)))
            )
        }

        @Test func `a folder that holds a used path stays, however old`() {
            let tool = "/work/app/.build/release/tool"
            #expect(
                retention.verdict(of: folder, age: .seconds(30 * 86_400), uses: ["/bin/zsh", tool])
                    == .keep(.used(by: tool))
            )
        }

        @Test func `a used path beside the folder does not keep it`() {
            #expect(
                retention.verdict(of: folder, age: .seconds(4 * 86_400), uses: ["/work/app/.build-old/tool"])
                    == .remove
            )
        }
    }
}
