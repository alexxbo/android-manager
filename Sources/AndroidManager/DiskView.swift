import AndroidManagerCore
import SwiftUI

struct DiskView: View {
    @EnvironmentObject var m: AppModel
    @State private var selected: Set<String> = []

    private var rows: [DiskRow] { DiskReport.build(installed: m.installed, avds: m.avds, scan: m.scan) }
    private var packageTotal: Int64 { m.installed.reduce(0) { $0 + $1.sizeBytes } }
    private var deviceTotal: Int64 { m.avds.reduce(0) { $0 + $1.sizeBytes } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 24) {
                stat("SDK packages", packageTotal)
                stat("Devices", deviceTotal)
                stat("Total", packageTotal + deviceTotal)
                Spacer()
            }
            HStack {
                Text("Projects folder: \(m.env.projectsRoot?.path ?? "not chosen")").lineLimit(1).truncationMode(.middle)
                Button(m.env.projectsRoot == nil ? "Choose…" : "Change…") { m.chooseProjectsRoot() }.disabled(m.busy)
                Button(m.env.projectsRoot == nil ? "Check projects…" : "Check projects") { m.checkProjects() }.disabled(m.busy)
                if m.scanning, let root = m.env.projectsRoot { Text("Scanning \(root.path)…").foregroundStyle(.secondary) }
                else if let s = m.scan {
                    Text("Checked \(AMFormat.date(s.date)) · \(s.usage.filesScanned) build files in \(s.usage.projects) projects under \(s.root)")
                        .foregroundStyle(.secondary)
                } else {
                    Text("\"Not found in projects\" appears after you press Check projects. Nothing is scanned on launch.").foregroundStyle(.secondary)
                }
            }
            HStack {
                Text("Name").frame(maxWidth: .infinity, alignment: .leading)
                Text("Kind").frame(width: 100, alignment: .leading)
                Text("Marks").frame(width: 260, alignment: .leading)
                Text("Size").frame(width: 90, alignment: .trailing)
            }.font(.callout).foregroundStyle(.secondary).padding(.leading, 16).padding(.trailing, 31)
            List(rows, selection: $selected) { r in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.name)
                        Text(r.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Text(r.kind.rawValue).frame(width: 100, alignment: .leading).foregroundStyle(.secondary)
                    HStack(spacing: 6) {
                        if r.obsolete { badge("obsolete", .yellow) }
                        if r.notFoundInProjects == true { badge("not found in projects", .orange) }
                    }.frame(width: 260, alignment: .leading)
                    Text(DiskSize.format(r.sizeBytes)).frame(width: 90, alignment: .trailing)
                }.tag(r.id)
            }.listStyle(.inset)
            HStack {
                Text("Select SDK packages to remove them. Devices are managed in the Devices tab.").font(.callout).foregroundStyle(.secondary)
                Spacer()
                Button("Remove selected packages…") {
                    let ids = selected.filter { $0.hasPrefix("SDK package:") }
                    let pk = m.installed.filter { p in ids.contains("\(DiskRow.Kind.package.rawValue):" + p.path) }
                    m.removePackages(pk)
                }.disabled(!selected.contains { $0.hasPrefix("SDK package:") } || m.busy || m.cliMissing)
            }
        }
    }

    private func stat(_ label: String, _ v: Int64) -> some View {
        VStack(alignment: .leading) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(DiskSize.format(v)).font(.title2.weight(.semibold))
        }
    }

    private func badge(_ t: String, _ c: Color) -> some View {
        Text(t).font(.caption).padding(.horizontal, 7).padding(.vertical, 2)
            .background(Capsule().fill(c.opacity(0.2))).overlay(Capsule().stroke(c.opacity(0.6)))
    }
}
