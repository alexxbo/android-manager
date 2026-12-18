import XCTest
@testable import AndroidManagerCore

/// Intent: "Confirm every change with items and sizes; run one at a time, streamed, with Cancel."
final class ChangeTests: XCTestCase {
    private func entry(_ path: String, _ version: String, installed: Bool = false, size: Int64 = 0) -> CatalogEntry {
        let inst = installed ? InstalledPackage(path: path, displayName: path, version: version, obsolete: false, directory: "/x", sizeBytes: size) : nil
        return CatalogEntry(path: path, version: version, title: path, channel: Channel.classify(path: path, version: version), installed: inst)
    }

    func testInstallArgumentsCarryVersionAndChannelFlag() {
        XCTAssertEqual(PlannedChange(kind: .install, entry: entry("build-tools/36.0.0-rc5", "36.0.0-rc.5")).arguments(),
                       ["sdk", "install", "--beta", "build-tools/36.0.0-rc5@36.0.0-rc.5"])
        XCTAssertEqual(PlannedChange(kind: .install, entry: entry("platform-tools", "37.0.3")).arguments(), ["sdk", "install", "platform-tools@37.0.3"])
        XCTAssertEqual(PlannedChange(kind: .install, entry: entry("platforms/android-canary-20261209", "19.0.0")).arguments().prefix(3).last, "--canary")
    }

    func testRemoveKnowsItsFreedSizeInstallDoesNot() {
        XCTAssertEqual(PlannedChange(kind: .remove, entry: entry("ndk/27.0.12077973", "27.0.12077973", installed: true, size: 2_400_000_000)).knownSize, 2_400_000_000)
        XCTAssertNil(PlannedChange(kind: .install, entry: entry("emulator", "37.3.10")).knownSize)
    }

    /// Real behavior of CLI 1.1: `sdk install nonexistent/foo` prints "Package nonexistent/foo not found." and exits 0.
    func testUnknownPackageWithExitZeroIsAFailure() {
        let r = CommandResult(exitCode: 0, output: "Package nonexistent/foo not found.\n", cancelled: false)
        XCTAssertEqual(ChangeRunner.judge(r), .failed("Package nonexistent/foo not found."))
        let noUrl = CommandResult(exitCode: 0, output: "No url for nonexistent/foo. Ignoring.\n", cancelled: false)
        XCTAssertEqual(ChangeRunner.judge(noUrl), .failed("No url for nonexistent/foo. Ignoring."))
        XCTAssertEqual(ChangeRunner.judge(CommandResult(exitCode: 0, output: "Deleting x", cancelled: false)), .done)
        XCTAssertEqual(ChangeRunner.judge(CommandResult(exitCode: 0, output: "", cancelled: true)), .cancelled)
    }

    func testProgressBarRedrawsAreSplitIntoLines() async {
        let lines = LockedLines()
        let r = await Runner.run("/usr/bin/printf", ["a 10%%\\ra 50%%\\ra 100%%\\ndone\\n"], onLine: { lines.add($0) })
        XCTAssertEqual(r.exitCode, 0)
        XCTAssertEqual(lines.all, ["a 10%", "a 50%", "a 100%", "done"])
    }

    func testCancelTerminatesTheRunningProcess() async throws {
        let t = Task { await Runner.run("/bin/sleep", ["30"]) }
        try await Task.sleep(nanoseconds: 300_000_000)
        t.cancel()
        let r = await t.value
        XCTAssertTrue(r.cancelled)
        XCTAssertNotEqual(r.exitCode, 0)
    }

    /// The missing-CLI state must be reachable on a machine that has the CLI installed.
    func testBinaryOverrideLetsARunPointAtAnAbsentCLI() {
        let absent = "/nonexistent/android"
        XCTAssertEqual(AMEnvironment.findAndroidBinary(environment: ["AM_ANDROID_BINARY": absent]), absent)
        XCTAssertNotEqual(AMEnvironment.findAndroidBinary(environment: [:]), absent)
    }

    func testChangesRunInOrderAndStopAtTheFirstFailure() async throws {
        let env = try makeScratchEnv()
        var failing = env
        failing.androidBinary = "/usr/bin/false"
        let a = PlannedChange(kind: .remove, entry: entry("a", "1.0.0")), b = PlannedChange(kind: .remove, entry: entry("b", "1.0.0"))
        let results = await ChangeRunner.run([a, b], env: failing, onLine: { _ in })
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results[0].0, a)
        XCTAssertEqual(results[0].1, .failed("Exit code 1"))
        var passing = env
        passing.androidBinary = "/usr/bin/true"
        let both = await ChangeRunner.run([b, a], env: passing, onLine: { _ in })
        XCTAssertEqual(both.map { $0.0 }, [b, a])
    }
}

final class LockedLines: @unchecked Sendable {
    private let l = NSLock(); private var v: [String] = []
    func add(_ s: String) { l.lock(); v.append(s); l.unlock() }
    var all: [String] { l.lock(); defer { l.unlock() }; return v }
}
