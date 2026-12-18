import AppKit
import AndroidManagerCore
import Foundation

extension AppModel {
    private func startNow(_ op: Operation) {
        guard !busy, !cliMissing else { return }
        begin(op)
        run()
    }

    func startDevice(_ a: AVD, cold: Bool) {
        let env = self.env
        let headless = ProcessInfo.processInfo.environment["AM_HEADLESS"] != nil
        startNow(Operation(title: cold ? "Cold boot \(a.displayName)" : "Start \(a.displayName)", verb: "Start", items: [], note: nil, danger: false, option: nil) { log, _ in
            try await DeviceActions(env: env).start(a, cold: cold, headless: headless, onLine: log)
            return "\(a.displayName) is running."
        })
    }

    func stopDevice(_ a: AVD) {
        let env = self.env
        startNow(Operation(title: "Stop \(a.displayName)", verb: "Stop", items: [], note: nil, danger: false, option: nil) { log, _ in
            try await DeviceActions(env: env).stop(a, onLine: log)
            return "\(a.displayName) stopped."
        })
    }

    func deleteSnapshot(_ a: AVD) {
        guard !busy else { return }
        let env = self.env
        statusMessage = "Measuring \(a.displayName)'s snapshot with qemu-img. This can take about 20 seconds."
        measuring = true
        Task {
            let estimate = await DeviceActions(env: env).reclaimableEstimate(a)
            measuring = false
            statusMessage = nil
            let items = [
                OperationItem(name: "Quick Boot snapshot default_boot", detail: "inside the *.qcow2 disks and snapshots/default_boot", size: estimate),
            ]
            begin(Operation(
                title: "Delete snapshot of \(a.displayName)", verb: "Delete snapshot", items: items,
                note: "The size is an estimate from qemu-img measure. Apps and data stay; the next start is a cold boot, as from a powered-off device. If the disk file does not shrink, it is compacted and keeps its backing file. Quick Boot saves a new snapshot when the device stops, unless Always cold boot is on.",
                danger: false, option: OperationOption(label: "Always cold boot (never save a snapshot on exit)", initial: a.alwaysColdBoot)
            ) { log, on in
                let act = DeviceActions(env: env)
                let r = try await act.deleteQuickBootSnapshot(a, onLine: log)
                try act.setAlwaysColdBoot(a, on)
                var msg = "Freed \(DiskSize.format(r.freedBytes))."
                if r.compacted { msg += " The disk was compacted." }
                if !r.notes.isEmpty { msg += " " + r.notes.joined(separator: " ") }
                return msg
            })
        }
    }

    func setAlwaysColdBoot(_ a: AVD, _ on: Bool) {
        try? DeviceActions(env: env).setAlwaysColdBoot(a, on)
        Task { await reload() }
    }

    func wipe(_ a: AVD) {
        let env = self.env
        let act = DeviceActions(env: env)
        let items = act.wipeCandidates(a).map {
            OperationItem(name: $0.lastPathComponent, detail: "in \(a.name).avd", size: DiskSize.allocated($0))
        }.sorted { ($0.size ?? 0) > ($1.size ?? 0) }
        begin(Operation(
            title: "Wipe data of \(a.displayName)", verb: "Wipe data", items: items,
            note: "Like the IDE's Wipe Data: everything in the device folder goes except config.ini, sdcard.img, user-settings.ini, boot.prop, environments, environment.ini and userdata.img. The device must be stopped.",
            danger: true, option: nil
        ) { _, _ in
            try await act.wipe(a)
            return "Wiped \(a.displayName)."
        })
    }

    func delete(_ a: AVD) {
        guard !cliMissing else { return }
        let env = self.env
        begin(Operation(
            title: "Delete \(a.displayName)", verb: "Delete device", items: [OperationItem(name: a.displayName, detail: a.directory.path, size: a.sizeBytes)],
            note: "Removes the device and its folder through the Android CLI. System images stay in the SDK.", danger: true, option: nil
        ) { log, _ in
            try await DeviceActions(env: env).delete(a)
            return "Deleted \(a.displayName)."
        })
    }

    func showInFinder(_ a: AVD) { NSWorkspace.shared.activateFileViewerSelecting([a.directory]) }
}
