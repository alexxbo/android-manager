import AndroidManagerCore
import AppKit
import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case platforms = "SDK Platforms", tools = "SDK Tools", sites = "SDK Update Sites", devices = "Devices", disk = "Disk"
    var id: String { rawValue }
}

struct ContentView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Manager for the Android SDK and Devices").font(.title3)
            if m.cliMissing { cliBanner }
            sdkLocation
            HStack(spacing: 8) {
                ForEach(MainTab.allCases) { t in
                    Button(t.rawValue) { m.tab = t }
                        .buttonStyle(TabButtonStyle(selected: m.tab == t))
                }
                Spacer()
                if m.loadingSDK || m.loadingList || m.scanning { ProgressView().controlSize(.small) }
            }
            Divider()
            Group {
                switch m.tab {
                case .platforms: SDKTabView(tab: .platforms)
                case .tools: SDKTabView(tab: .tools)
                case .sites: UpdateSitesView()
                case .devices: DevicesView()
                case .disk: DiskView()
                }
            }
            if let s = m.statusMessage { Text(s).foregroundStyle(.orange).font(.callout) }
        }
        .padding(20)
        .sheet(item: Binding(get: { m.operation }, set: { _ in })) { op in OperationSheet(op: op) }
    }

    private var cliBanner: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.yellow)
            Text("The Android CLI is not installed, so SDK changes and device start, stop and delete are off. Install it with:")
            Text(AppModel.cliInstallCommand).font(.system(.body, design: .monospaced)).textSelection(.enabled)
            Button("Copy") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(AppModel.cliInstallCommand, forType: .string) }
        }
        .padding(10).background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.12)))
    }

    private var sdkLocation: some View {
        HStack {
            Text("Android SDK Location:")
            if m.editingSDK {
                TextField("SDK path", text: $m.sdkPathText).textFieldStyle(.roundedBorder).frame(maxWidth: 520)
                Button("Browse…") { m.browseSDK() }
                Button("Save") { m.applySDKPath() }.disabled(m.sdkPathText.isEmpty)
                Button("Cancel") { m.sdkPathText = m.env.sdk.path; m.editingSDK = false }
            } else {
                Text(m.env.sdk.path)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 6).stroke(.secondary.opacity(0.5)))
                    .textSelection(.enabled)
                Button("Edit") { m.editingSDK = true }.buttonStyle(.link)
            }
            Spacer()
            if !m.engineVersion.isEmpty { Text("Android CLI \(m.engineVersion)").font(.caption).foregroundStyle(.secondary) }
        }
    }
}

struct TabButtonStyle: ButtonStyle {
    let selected: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 14).padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 8).fill(selected ? Color.accentColor.opacity(0.35) : .clear))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? Color.accentColor : .clear))
            .foregroundStyle(.primary)
    }
}
