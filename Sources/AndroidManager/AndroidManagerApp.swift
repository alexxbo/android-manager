import AppKit
import AndroidManagerCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ n: Notification) {
        DefaultsMigration.runOnLaunch()
    }
    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.appearance = NSAppearance(named: .darkAqua)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }
}

@main
struct AndroidManagerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup("SDK Manager for Android") {
            ContentView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .frame(minWidth: 960, minHeight: 640)
                .task {
                    await model.version()
                    await model.reload()
                    if let dir = ProcessInfo.processInfo.environment["AM_SNAPSHOT_DIR"] { await SnapshotDriver.run(model: model, dir: dir) }
                }
        }
        .defaultSize(width: 1100, height: 760)
    }
}
