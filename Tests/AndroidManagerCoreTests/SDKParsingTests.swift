import XCTest
@testable import AndroidManagerCore

/// Intent: "Installed packages from package.xml ... available by parsing `android sdk list --all --all-versions`"
/// on real CLI 1.1 output.
final class SDKParsingTests: XCTestCase {
    func testAvailableListFromRealCLICapture() throws {
        let r = SDKListParser.parse(try fixture("sdk-list-all-all-versions.txt"))
        XCTAssertEqual(r.installed.count, 0)
        XCTAssertEqual(r.available.count, 700)
        XCTAssertEqual(r.available[0], ListedPackage(path: "add-ons/addon-google_apis-google-10", version: "2.0.0", description: "Google APIs"))
        let emulator = r.available.first { $0.path == "emulator" }
        XCTAssertEqual(emulator?.version, "37.3.10")
        XCTAssertEqual(emulator?.description, "Android Emulator")
    }

    func testAllVersionsListsSeveralRevisionsOfOnePath() throws {
        let r = SDKListParser.parse(try fixture("sdk-list-all-all-versions.txt"))
        let bundle = r.available.filter { $0.path == "ndk-bundle" }.map(\.version)
        XCTAssertEqual(bundle.count, 14)
        XCTAssertTrue(bundle.contains("22.1.7171670") && bundle.contains("17.2.4988734"))
    }

    func testInstalledSectionOfRealCapture() throws {
        let r = SDKListParser.parse(try fixture("sdk-list-installed.txt"))
        XCTAssertEqual(r.installed, [ListedPackage(path: "platform-tools", version: "37.0.3", description: "Android SDK Platform-Tools")])
        XCTAssertTrue(r.available.isEmpty)
    }

    func testChannelsFollowPathAndVersion() throws {
        let r = SDKListParser.parse(try fixture("sdk-list-all-all-versions.txt")).available
        func channel(_ p: String) -> Channel? { r.first { $0.path == p }?.channel }
        XCTAssertEqual(channel("platform-tools"), .stable)
        XCTAssertEqual(channel("cmdline-tools/16.0-alpha01"), .beta)
        XCTAssertEqual(channel("build-tools/36.0.0-rc5"), .beta)
        XCTAssertEqual(channel("platforms/android-canary-20260909"), .canary)
        XCTAssertEqual(Channel.classify(path: "platforms/android-CANARY", version: "15.0.0"), .canary)
    }

    func testVersionOrderPutsPreviewBelowRelease() {
        XCTAssertEqual(VersionOrder.compare("36.0.0-rc.5", "36.0.0"), .orderedAscending)
        XCTAssertEqual(VersionOrder.compare("37.0.3", "37.0.10"), .orderedAscending)
        XCTAssertEqual(VersionOrder.compare("24.0", "24.0.0"), .orderedSame)
    }

    func testPackageXMLOfObsoleteToolsFromRealSDK() throws {
        let p = try XCTUnwrap(PackageXMLParser.parse(try fixtureData("real-sdk/tools.package.xml")))
        XCTAssertEqual(p.path, "tools")
        XCTAssertTrue(p.obsolete)
        XCTAssertEqual(p.version, "26.1.1")
        XCTAssertEqual(p.displayName, "Android SDK Tools")
    }

    func testPackageXMLSystemImageIgnoresDependencyRevision() throws {
        let p = try XCTUnwrap(PackageXMLParser.parse(try fixtureData("real-sdk/system-images_android-37.2_google_apis_playstore_ps16k_arm64-v8a.package.xml")))
        XCTAssertEqual(p.path, "system-images/android-37.2/google_apis_playstore_ps16k/arm64-v8a")
        XCTAssertEqual(p.version, "7.0.0")
        XCTAssertFalse(p.obsolete)
    }

    func testPackageXMLVersionsMatchTheCLIListing() throws {
        let em = try XCTUnwrap(PackageXMLParser.parse(try fixtureData("real-sdk/emulator.package.xml")))
        XCTAssertEqual(em.version, "37.3.10")
        let ndk = try XCTUnwrap(PackageXMLParser.parse(try fixtureData("real-sdk/ndk_27.0.12077973.package.xml")))
        XCTAssertEqual(ndk.path, "ndk/27.0.12077973")
        XCTAssertEqual(ndk.version, "27.0.12077973")
        let extra = try XCTUnwrap(PackageXMLParser.parse(try fixtureData("real-sdk/extras_google_market_licensing.package.xml")))
        XCTAssertEqual(extra.path, "extras/google/market_licensing")
        XCTAssertEqual(extra.version, "1.0.0")
    }

    func testBrokenPackageXMLIsRejected() {
        XCTAssertNil(PackageXMLParser.parse(Data("<not-xml".utf8)))
    }

    func testScannerFindsPackagesAndNeverDescendsIntoOne() throws {
        let env = try makeScratchEnv()
        let pt = env.sdk.appendingPathComponent("platform-tools")
        try FileManager.default.createDirectory(at: pt.appendingPathComponent("deep/nested"), withIntermediateDirectories: true)
        try fixtureData("real-sdk/emulator.package.xml").write(to: pt.appendingPathComponent("package.xml"))
        try fixtureData("real-sdk/tools.package.xml").write(to: pt.appendingPathComponent("deep/nested/package.xml"))
        try Data(count: 100_000).write(to: pt.appendingPathComponent("adb"))
        let found = SDKScanner.installed(sdk: env.sdk)
        XCTAssertEqual(found.count, 1)
        XCTAssertGreaterThanOrEqual(found[0].sizeBytes, 100_000)
    }
}
