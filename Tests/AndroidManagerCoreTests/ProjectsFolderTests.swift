import XCTest
@testable import AndroidManagerCore

/// Intent: a fresh install has no projects folder built in (the old default was one developer's own folder layout);
/// it has one only after the user picks it, and the picker opens at Android Studio's projects folder when that exists.
final class ProjectsFolderTests: XCTestCase {
    private func scratchHome() throws -> URL {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("am-test-\(UUID().uuidString)")
        let home = root.appendingPathComponent("home")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: root) }
        return home
    }

    func testFreshInstallHasNoProjectsFolderUntilOneIsSaved() throws {
        let home = try scratchHome()
        XCTAssertNil(AMEnvironment.current(environment: ["HOME": home.path]).projectsRoot)

        let chosen = home.appendingPathComponent("code/android")
        try SavedSettings(projectsRoot: chosen.path)
            .save(supportDir: home.appendingPathComponent("Library/Application Support/AndroidManager"))
        XCTAssertEqual(AMEnvironment.current(environment: ["HOME": home.path]).projectsRoot?.path, chosen.path)
    }

    func testPickerOpensAtAndroidStudioProjectsOnlyWhenItExists() throws {
        let home = try scratchHome()
        var env = AMEnvironment.current(environment: ["HOME": home.path])
        XCTAssertEqual(env.projectsPickerStart.path, home.path)

        let studio = home.appendingPathComponent("AndroidStudioProjects")
        try FileManager.default.createDirectory(at: studio, withIntermediateDirectories: true)
        XCTAssertEqual(env.projectsPickerStart.path, studio.path)

        let chosen = home.appendingPathComponent("code/android")
        env.projectsRoot = chosen
        XCTAssertEqual(env.projectsPickerStart.path, chosen.path)
    }
}
