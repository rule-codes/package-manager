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

    @Test func `the root of the disk names no lock`() throws {
        #expect(Package.Lock.Name(scratch: try Path::Path(validating: "/")) == nil)
    }

    @Test func `a name of exactly the limit is kept whole, and a cut never splits a character`() throws {
        let whole = try #require(Package.Lock.Name(scratch: Path::Path(validating: "/" + Swift::String(repeating: "a", count: 249))))
        #expect(whole.value == "_" + Swift::String(repeating: "a", count: 249) + ".lock")
        let cut = try #require(Package.Lock.Name(scratch: Path::Path(validating: "/" + Swift::String(repeating: "é", count: 200) + "b")))
        #expect(cut.value == Swift::String(repeating: "é", count: 124) + "b.lock")
    }

    @Test func `a relative folder names no lock`() throws {
        #expect(Package.Lock.Name(scratch: try Path::Path(validating: "work/.build")) == nil)
    }
}
