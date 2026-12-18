import XCTest
@testable import AndroidManagerCore

/// Intent: "not found in projects" only from a Check projects scan of build files; kept with its date; no scan on launch.
final class ProjectTests: XCTestCase {
    func testGradleKeyForms() {
        var u = ProjectUsage()
        ProjectScanner.scan(text: """
        android {
            compileSdk = 36
            compileSdkVersion 34
            compileSdk { version = release(37, 2) }
            buildToolsVersion "36.0.0"
            ndkVersion = "27.1.12297006"
            ndkVersion libs.versions.ndk.get()
            compileSdkPreview "Tiramisu"
        }
        """, into: &u)
        XCTAssertEqual(u.compileSdks, ["36", "34", "37.2"])
        XCTAssertEqual(u.buildTools, ["36.0.0"])
        XCTAssertEqual(u.ndks, ["27.1.12297006"])
    }

    func testScanReadsBuildFilesAndSkipsDependencyFolders() throws {
        let env = try makeScratchEnv()
        let root = env.projectsRoot
        func write(_ p: String, _ t: String) throws {
            let u = root.appendingPathComponent(p)
            try FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
            try t.write(to: u, atomically: true, encoding: .utf8)
        }
        try write("app/settings.gradle", "")
        try write("app/app/build.gradle", "android { compileSdk 36\n ndkVersion \"27.1.12297006\" }")
        try write("app/node_modules/x/build.gradle", "android { compileSdk 21 }")
        try write("app/build/gen/build.gradle", "android { compileSdk 22 }")
        let r = ProjectScanner.scan(root: root, now: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertEqual(r.usage.compileSdks, ["36"])
        XCTAssertEqual(r.usage.filesScanned, 1)
        XCTAssertEqual(r.usage.projects, 1)
    }

    func testResultIsKeptWithItsDate() throws {
        let env = try makeScratchEnv()
        let store = ScanStore(supportDir: env.supportDir)
        XCTAssertNil(store.load())
        var u = ProjectUsage(); u.ndks = ["27.1.12297006"]
        let r = ScanResult(date: Date(timeIntervalSince1970: 1_800_000_000), root: "/p", usage: u)
        try store.save(r)
        XCTAssertEqual(store.load(), r)
    }

    /// The real finding behind the feature: NDK 27.0 is installed, but projects use 27.1.
    func testDiskMarksUnusedPackagesOnlyAfterAScan() {
        func pkg(_ p: String, _ v: String, _ size: Int64, obsolete: Bool = false) -> InstalledPackage {
            InstalledPackage(path: p, displayName: p, version: v, obsolete: obsolete, directory: "/x", sizeBytes: size)
        }
        let installed = [pkg("ndk/27.0.12077973", "27.0.12077973", 2_400_000_000), pkg("ndk/27.1.12297006", "27.1.12297006", 2_400_000_000),
                         pkg("platforms/android-37.2", "2.0.0", 100), pkg("tools", "26.1.1", 5, obsolete: true), pkg("emulator", "37.3.10", 9)]
        let before = DiskReport.build(installed: installed, avds: [], scan: nil)
        XCTAssertTrue(before.allSatisfy { $0.notFoundInProjects == nil })
        var u = ProjectUsage(); u.ndks = ["27.1.12297006"]; u.compileSdks = ["37.2"]
        let rows = DiskReport.build(installed: installed, avds: [], scan: ScanResult(date: Date(), root: "/p", usage: u))
        func mark(_ n: String) -> Bool? { rows.first { $0.name == n }?.notFoundInProjects }
        XCTAssertEqual(mark("ndk/27.0.12077973"), true)
        XCTAssertEqual(mark("ndk/27.1.12297006"), false)
        XCTAssertEqual(mark("platforms/android-37.2"), false)
        XCTAssertNil(mark("emulator"))
        XCTAssertEqual(rows.first { $0.name == "tools" }?.obsolete, true)
    }

    func testPlatformMatchesWithAndWithoutDotZero() {
        var u = ProjectUsage(); u.compileSdks = ["37"]
        let p = InstalledPackage(path: "platforms/android-37.0", displayName: "x", version: "2.0.0", obsolete: false, directory: "", sizeBytes: 0)
        XCTAssertEqual(DiskReport.unused(p, u), false)
    }
}
