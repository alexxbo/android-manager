import XCTest
@testable import AndroidManagerCore

/// Intent: the bundle id change keeps the old settings through a one-time copy of the app.android-manager defaults.
final class DefaultsMigrationTests: XCTestCase {
    private func scratch() -> UserDefaults {
        let name = "am-test-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        addTeardownBlock { d.removePersistentDomain(forName: name) }
        return d
    }

    private let old: [String: Any] = ["NSWindow Frame main": "100 100 1100 760 0 0 1920 1080", "selectedTab": 2]

    func testCopiesOldValuesOnceAndKeepsNewerOnes() {
        let d = scratch()
        d.set(1, forKey: "selectedTab")
        XCTAssertEqual(DefaultsMigration.run(oldDomain: old, into: d), 1)
        XCTAssertEqual(d.string(forKey: "NSWindow Frame main"), "100 100 1100 760 0 0 1920 1080")
        XCTAssertEqual(d.integer(forKey: "selectedTab"), 1)
        d.removeObject(forKey: "NSWindow Frame main")
        XCTAssertEqual(DefaultsMigration.run(oldDomain: old, into: d), 0)
        XCTAssertNil(d.object(forKey: "NSWindow Frame main"))
    }

    func testNoOldDomainCopiesNothing() {
        let d = scratch()
        XCTAssertEqual(DefaultsMigration.run(oldDomain: nil, into: d), 0)
    }
}
