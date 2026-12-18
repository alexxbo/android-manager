import AndroidManagerCore
import SwiftUI

struct SDKTabView: View {
    @EnvironmentObject var m: AppModel
    let tab: CatalogTab

    private var blurb: String {
        tab == .platforms
            ? "Each Android SDK Platform package includes the Android platform for an API level. Turn on \"Show package details\" to list system images and sources."
            : "Below are the available SDK developer tools. Turn on \"Show package details\" to display every version of an SDK Tool."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(blurb).foregroundStyle(.secondary)
            if m.available.isEmpty {
                HStack {
                    Text("The package list has not been loaded yet. Installed packages below come from disk.").foregroundStyle(.secondary)
                    Button("Load package list") { m.fetchAvailable() }.disabled(m.busy || m.cliMissing)
                }
            }
            header
            List {
                ForEach(Catalog.groups(m.catalog, tab: tab, filter: m.filter)) { g in
                    GroupSection(group: g)
                }
            }
            .listStyle(.inset)
            footer
        }
    }

    private var header: some View {
        HStack {
            Text("Name").frame(maxWidth: .infinity, alignment: .leading)
            Text("Version").frame(width: 130, alignment: .leading)
            Text("Status").frame(width: 170, alignment: .leading)
            Text("Size").frame(width: 80, alignment: .trailing)
        }
        .font(.callout).foregroundStyle(.secondary).padding(.leading, 62).padding(.trailing, 31)
    }

    private var footer: some View {
        HStack(spacing: 16) {
            Button("Refresh list") { m.fetchAvailable() }.disabled(m.busy || m.cliMissing)
            if let d = m.availableDate { Text("List loaded \(AMFormat.date(d))").font(.caption).foregroundStyle(.secondary) }
            Spacer()
            Picker("Include", selection: $m.filter.channel) {
                ForEach(Channel.allCases, id: \.self) { Text($0.title).tag($0) }
            }.pickerStyle(.segmented).frame(width: 260)
            Toggle("Hide obsolete packages", isOn: $m.filter.hideObsolete)
            Toggle("Show package details", isOn: $m.filter.showDetails)
            Button("Apply (\(m.plannedChanges.count))") { m.reviewChanges() }
                .buttonStyle(.borderedProminent).disabled(m.plannedChanges.isEmpty || m.busy || m.cliMissing)
        }
    }
}

struct GroupSection: View {
    let group: CatalogGroup
    @State private var expanded = true

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            ForEach(group.entries) { e in PackageRow(entry: e) }
        } label: { Text("\(group.title)  (\(group.entries.count))").fontWeight(.semibold) }
    }
}

struct PackageRow: View {
    @EnvironmentObject var m: AppModel
    let entry: CatalogEntry

    var body: some View {
        let want = m.desired(entry)
        HStack {
            Button { m.toggle(entry) } label: {
                Image(systemName: want ? "checkmark.square.fill" : "square")
                    .foregroundStyle(want ? Color.accentColor : .secondary)
            }.buttonStyle(.plain).disabled(m.busy)
            Text(entry.title).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            Text(entry.version).frame(width: 130, alignment: .leading).foregroundStyle(.secondary)
            statusView.frame(width: 170, alignment: .leading)
            Text(entry.installed.map { DiskSize.format($0.sizeBytes) } ?? "").frame(width: 80, alignment: .trailing).foregroundStyle(.secondary)
        }
        .padding(.leading, 8)
    }

    @ViewBuilder private var statusView: some View {
        if let upd = entry.updateTo {
            HStack(spacing: 6) {
                Text("Update: \(upd)").foregroundStyle(.orange)
                Button(m.pendingUpdates.contains(entry.id) ? "Queued" : "Update") {
                    if m.pendingUpdates.contains(entry.id) { m.pendingUpdates.remove(entry.id) } else { m.pendingUpdates.insert(entry.id) }
                }.controlSize(.small).disabled(m.busy)
            }
        } else if entry.obsolete {
            Text("Installed (obsolete)").foregroundStyle(.yellow)
        } else if m.pending[entry.id] == true {
            Text("Will install").foregroundStyle(Color.accentColor)
        } else if m.pending[entry.id] == false {
            Text("Will remove").foregroundStyle(.red)
        } else {
            Text(entry.isInstalled ? "Installed" : "Not installed").foregroundStyle(entry.isInstalled ? .primary : .secondary)
        }
    }
}

struct UpdateSitesView: View {
    @EnvironmentObject var m: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("These channels are consulted for installing and updating SDK platforms and tools. The Android CLI owns the list, so it is read-only here.")
                .foregroundStyle(.secondary)
            Grid(alignment: .leading, horizontalSpacing: 28, verticalSpacing: 10) {
                GridRow {
                    Text("Channel").foregroundStyle(.secondary); Text("Packages listed").foregroundStyle(.secondary)
                    Text("Installed").foregroundStyle(.secondary); Text("CLI flag").foregroundStyle(.secondary)
                    Text("Source").foregroundStyle(.secondary)
                }
                Divider().gridCellUnsizedAxes(.horizontal)
                ForEach(Channel.allCases, id: \.self) { c in
                    GridRow {
                        Text(c.title)
                        Text("\(m.available.filter { $0.channel == c }.count)")
                        Text("\(m.catalog.filter { $0.isInstalled && $0.channel == c }.count)")
                        Text(c.installFlag ?? "none").font(.system(.body, design: .monospaced))
                        Text("https://dl.google.com/android/repository (through android sdk list --all)").foregroundStyle(.secondary)
                    }
                }
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 8).stroke(.secondary.opacity(0.4)))
            Text("Beta and Canary packages are shown in SDK Platforms and SDK Tools when you pick them in the Include control at the bottom of those tabs.")
                .font(.callout).foregroundStyle(.secondary)
            Spacer()
        }
    }
}
