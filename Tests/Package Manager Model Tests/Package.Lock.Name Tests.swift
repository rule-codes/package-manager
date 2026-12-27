import Package_Manager_Model
import Path
import Testing

@Suite struct `Package.Lock.Name Tests` {
    @Test func `the whole path of the scratch folder names the lock`() throws {
        let name = Package.Lock.Name(scratch: try Path::Path(validating: "/Users/sample/work:one/.build"))
        #expect(name?.value == "_Users_sample_work_one_.build.lock")
    }

    @Test func `a long path keeps its end, within the file name limit`() throws {
        let long = "/" + Swift::String(repeating: "é", count: 200) + "/.build"
        let name = try #require(Package.Lock.Name(scratch: try Path::Path(validating: long)))
        #expect(name.value.utf8.count <= 255)
        #expect(name.value.hasSuffix("é_.build.lock"))
    }

    @Test func `a relative folder names no lock`() throws {
        #expect(Package.Lock.Name(scratch: try Path::Path(validating: "work/.build")) == nil)
    }
}
