import AppKit
import AndroidManagerCore
import SwiftUI

/// Test hook: when AM_SNAPSHOT_DIR is set, the app writes a PNG of each tab (and of any sheet) from its own
/// window, so screenshots need no screen-recording permission. AM_SHOTS picks the steps.
@MainActor
enum SnapshotDriver {
    static func run(model m: AppModel, dir: String) async {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        let steps = (ProcessInfo.processInfo.environment["AM_SHOTS"] ?? "platforms,tools,sites,devices,disk").split(separator: ",").map(String.init)
        while m.loadingSDK { try? await Task.sleep(nanoseconds: 300_000_000) }
        func avd(_ name: String?) -> AVD? { name.flatMap { n in m.avds.first { $0.name == n } } ?? m.avds.first }
        func waitOperation() async { for _ in 0..<240 where m.operation == nil { try? await Task.sleep(nanoseconds: 500_000_000) } }
        var counter = 0
        for s in steps {
            let parts = s.split(separator: ":", maxSplits: 1).map(String.init)
            let verb = parts[0], arg = parts.count > 1 ? parts[1] : nil
            switch verb {
            case "platforms": m.tab = .platforms
            case "tools": m.tab = .tools
            case "sites": m.tab = .sites
            case "devices": m.tab = .devices
            case "disk": m.tab = .disk
            case "details": m.filter.showDetails = true
            case "nodetails": m.filter.showDetails = false
            case "beta": m.filter.channel = .beta
            case "canary": m.filter.channel = .canary
            case "reload": await m.reload()
            case "scan": m.tab = .disk; m.checkProjects(); while m.scanning { try? await Task.sleep(nanoseconds: 300_000_000) }
            case "fetch": m.fetchAvailable(); try? await Task.sleep(nanoseconds: 500_000_000); while m.loadingList { try? await Task.sleep(nanoseconds: 300_000_000) }
            case "pick": if let e = m.catalog.first(where: { $0.path == arg && ($0.isInstalled || $0.channel == .stable) }) { m.toggle(e) }
            case "update": if let e = m.catalog.first(where: { $0.path == arg && $0.isInstalled }) { m.pendingUpdates.insert(e.id) }
            case "confirm-changes": m.reviewChanges()
            case "confirm-wipe": if let a = avd(arg) { m.wipe(a) }
            case "confirm-snapshot": if let a = avd(arg) { m.deleteSnapshot(a); await waitOperation() }
            case "confirm-delete": if let a = avd(arg) { m.delete(a) }
            case "start": if let a = avd(arg) { m.startDevice(a, cold: false) }
            case "coldboot": if let a = avd(arg) { m.startDevice(a, cold: true) }
            case "stop": if let a = avd(arg) { m.stopDevice(a) }
            case "close": m.closeOperation()
            case "appearance": NSApp.appearance = NSAppearance(named: arg == "light" ? .aqua : .darkAqua)
            case "more": if let a = avd(arg) { m.menu.triggers["more:\(a.name)"]?() }
            case "closemenu": m.menu.close()
            case "expand": m.tab = .tools
            case "run": m.run()
            case "wait-done":
                while true { if case .finished = m.phase { break }; try? await Task.sleep(nanoseconds: 500_000_000) }
            default: break
            }
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if !["nodetails", "beta", "close", "run", "reload", "appearance", "closemenu"].contains(verb) { counter += 1; capture(name: String(format: "%02d-", counter) + s.replacingOccurrences(of: ":", with: "-").replacingOccurrences(of: "/", with: "_"), dir: dir) }
        }
        if ProcessInfo.processInfo.environment["AM_SNAPSHOT_QUIT"] != nil { NSApp.terminate(nil) }
    }

    static func capture(name: String, dir: String) {
        guard let w = NSApp.windows.first(where: { $0.isVisible && $0.sheetParent == nil }), let v = w.contentView else { return }
        write(v, "\(dir)/\(name).png")
        if let sheet = w.sheets.first, let sv = sheet.contentView { write(sv, "\(dir)/\(name)-sheet.png") }
    }

    static func write(_ v: NSView, _ path: String) {
        guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds), let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        v.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            v.bounds.fill()
        }
        NSGraphicsContext.restoreGraphicsState()
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
