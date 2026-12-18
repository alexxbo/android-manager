import AndroidManagerCore
import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !m.emulatorInstalled {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
                    Text("The Android Emulator package is not installed in this SDK, so devices cannot start.")
                    Button("Install emulator…") { m.installEmulator() }.disabled(m.busy || m.cliMissing)
                }
                .padding(10).background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.12)))
            }
            Text("Devices in \(m.env.avdHome.path). The app does not create devices; an agent does, with the recipe in AGENTS.md.")
                .font(.callout).foregroundStyle(.secondary)
            HStack {
                Text("Device").frame(maxWidth: .infinity, alignment: .leading)
                Text("System image").frame(width: 330, alignment: .leading)
                Text("Size").frame(width: 80, alignment: .trailing)
                Text("State").frame(width: 100, alignment: .leading)
                Text("").frame(width: 230)
            }.font(.callout).foregroundStyle(.secondary).padding(.leading, 16).padding(.trailing, 31)
            List(m.avds) { a in DeviceRow(avd: a) }.listStyle(.inset)
            HStack {
                Text("Total: \(DiskSize.format(m.avds.reduce(0) { $0 + $1.sizeBytes })) in \(m.avds.count) device(s)").foregroundStyle(.secondary)
                Spacer()
                Button("Refresh") { Task { await m.reload() } }.disabled(m.busy)
            }
        }
    }
}

struct DeviceRow: View {
    @EnvironmentObject var m: AppModel
    let avd: AVD

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(avd.displayName).fontWeight(.medium)
                Text(avd.name + (avd.alwaysColdBoot ? " · always cold boot" : "")).font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(avd.imageLabel).lineLimit(1)
                if !avd.imageInstalled { Text("Image not installed").font(.caption).foregroundStyle(.orange) }
            }.frame(width: 330, alignment: .leading)
            VStack(alignment: .trailing, spacing: 2) {
                Text(DiskSize.format(avd.sizeBytes))
                if avd.hasQuickBootSnapshot { Text("has snapshot").font(.caption).foregroundStyle(.secondary) }
            }.frame(width: 80, alignment: .trailing)
            HStack(spacing: 5) {
                Circle().fill(avd.running ? Color.green : Color.gray).frame(width: 8, height: 8)
                Text(avd.running ? "Running" : "Stopped")
            }.frame(width: 100, alignment: .leading)
            HStack {
                if avd.running {
                    Button("Stop") { m.stopDevice(avd) }.disabled(m.cliMissing)
                } else {
                    Button("Start") { m.startDevice(avd, cold: false) }.disabled(m.cliMissing)
                }
                Menu {
                    Button("Cold boot") { m.startDevice(avd, cold: true) }.disabled(avd.running)
                    Button("Delete snapshot…") { m.deleteSnapshot(avd) }.disabled(avd.running)
                    Toggle("Always cold boot", isOn: Binding(get: { avd.alwaysColdBoot }, set: { m.setAlwaysColdBoot(avd, $0) })).disabled(avd.running)
                    Divider()
                    Button("Wipe data…") { m.wipe(avd) }.disabled(avd.running)
                    Button("Delete…") { m.delete(avd) }.disabled(avd.running)
                    Divider()
                    Button("Show in Finder") { m.showInFinder(avd) }
                } label: { Text("More") }.frame(width: 90)
            }.frame(width: 230, alignment: .trailing).disabled(m.operation != nil)
        }
        .padding(.vertical, 4)
    }
}
