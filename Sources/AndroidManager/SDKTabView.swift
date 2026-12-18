import AndroidManagerCore
import SwiftUI

/// SDK Platforms and SDK Tools share one layout: the same controls in the same places.
struct SDKTabView: View {
    @EnvironmentObject var m: AppModel
    let tab: CatalogTab

    private var blurb: String {
        tab == .platforms
            ? "Each Android SDK Platform package includes the Android platform for an API level. Turn on \"Show package details\" to list system images and sources."
            : "Below are the available SDK developer tools. Turn on \"Show package details\" to display every version of an SDK Tool."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(blurb).font(M3Type.bodyMedium).foregroundStyle(M3.onSurfaceVariant)
            if m.available.isEmpty {
                M3Banner(message: "The package list has not been loaded yet. Installed packages below come from disk.", tone: .primary) {
                    M3Button(title: "Load package list", kind: .tonal, compact: true) { m.fetchAvailable() }.disabled(m.busy || m.cliMissing)
                }
            }
            filters
            packageList
            footer
        }
    }

    private var filters: some View {
        HStack(spacing: 12) {
            Text("Include").font(M3Type.labelMedium).foregroundStyle(M3.onSurfaceVariant)
            M3ButtonGroup(options: Channel.allCases, selection: $m.filter.channel) { $0.title }
            Toggle("Hide obsolete packages", isOn: $m.filter.hideObsolete).toggleStyle(M3FilterChipStyle())
            Toggle("Show package details", isOn: $m.filter.showDetails).toggleStyle(M3FilterChipStyle())
            Spacer(minLength: 0)
        }
    }

    /// Aligned to the row columns of PackageRow: group inset 8 + row inset 4 + checkbox frame 40 + spacing 8 puts the
    /// title at 60 pt. The header lives inside the scroll content, so it shares the rows' width whatever the scroller style.
    private func columnHeader(compact: Bool) -> some View {
        HStack(spacing: 8) {
            Text("Name").frame(maxWidth: .infinity, alignment: .leading)
            Text("Version").frame(width: compact ? 64 : 96, alignment: .trailing)
            Text("Status").frame(width: compact ? 128 : 200, alignment: .leading)
            Text("Size").frame(width: compact ? 64 : 72, alignment: .trailing)
        }
        .font(M3Type.labelMedium).foregroundStyle(M3.onSurfaceVariant)
        .padding(.leading, 60).padding(.trailing, 16).padding(.vertical, 4)
    }

    private var packageList: some View {
        GeometryReader { geo in
            let groups = Catalog.groups(m.catalog, tab: tab, filter: m.filter)
            let columns = tab == .tools && geo.size.width >= 1000 ? 2 : 1
            ScrollView {
                columnsLayout(groups, columns: columns)
                    .padding(.bottom, 8)
            }
            .scrollIndicators(.automatic)
        }
    }

    @ViewBuilder private func columnsLayout(_ groups: [CatalogGroup], columns: Int) -> some View {
        if columns == 1 {
            // Pinned, and opaque like the pane behind it, so rows scroll under the header.
            LazyVStack(spacing: 12, pinnedViews: [.sectionHeaders]) {
                Section(header: columnHeader(compact: false).frame(maxWidth: .infinity).background(M3.surfaceContainerLow)) {
                    ForEach(groups) { GroupSection(group: $0, tab: tab, compact: false) }
                }
            }
        } else {
            // Alternate groups between the columns, so each keeps the list's order and the heights stay close.
            HStack(alignment: .top, spacing: 12) {
                ForEach(0..<columns, id: \.self) { c in
                    LazyVStack(spacing: 12) {
                        columnHeader(compact: true)
                        ForEach(Array(groups.enumerated()).filter { $0.offset % columns == c }, id: \.element.id) { GroupSection(group: $0.element, tab: tab, compact: true) }
                    }.frame(maxWidth: .infinity, alignment: .top)
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 16) {
            M3Button(title: "Refresh list", icon: .refresh, kind: .outlined) { m.fetchAvailable() }.disabled(m.busy || m.cliMissing)
            if let d = m.availableDate { Text("List loaded \(AMFormat.date(d))").font(M3Type.bodySmall).foregroundStyle(M3.onSurfaceVariant) }
            Spacer()
            M3ExtendedFAB(title: "Apply (\(m.plannedChanges.count))", icon: .download) { m.reviewChanges() }
                .disabled(m.plannedChanges.isEmpty || m.busy || m.cliMissing)
        }
    }
}

struct GroupSection: View {
    @EnvironmentObject var m: AppModel
    let group: CatalogGroup
    let tab: CatalogTab
    let compact: Bool
    @State private var expanded = true

    private var anyPending: Bool { group.entries.contains { m.pending[$0.id] != nil || m.pendingUpdates.contains($0.id) } }
    private var anyInstalled: Bool { group.entries.contains { $0.isInstalled } }

    var body: some View {
        VStack(spacing: 0) {
            Button { withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() } } label: {
                HStack(spacing: 14) {
                    badge
                    Text(group.title).font(M3Type.titleMedium).foregroundStyle(M3.onSurface).lineLimit(1)
                    Spacer(minLength: 8)
                    Text("\(group.entries.count)").font(M3Type.flex(26, weight: 800, width: 70)).foregroundStyle(M3.onSurfaceVariant)
                    M3Icon(.expandMore, size: 24).foregroundStyle(M3.onSurfaceVariant).rotationEffect(.degrees(expanded ? 0 : -90))
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain).focusEffectDisabled()
            .accessibilityLabel("\(group.title), \(group.entries.count) packages")
            .accessibilityValue(expanded ? "expanded" : "collapsed")
            .accessibilityAddTraits(.isButton)
            if expanded {
                VStack(spacing: 2) {
                    ForEach(group.entries) { e in PackageRow(entry: e, compact: compact) }
                }
                .padding(.horizontal, 8).padding(.bottom, 8)
            }
        }
        .m3Surface(M3.surfaceContainer, radius: 20)
    }

    private var badge: some View {
        let container = anyPending ? M3.primaryContainer : (anyInstalled ? M3.okContainer : M3.surfaceContainerHighest)
        let content = anyPending ? M3.onPrimaryContainer : (anyInstalled ? M3.onOkContainer : M3.onSurfaceVariant)
        return Group {
            if tab == .platforms {
                M3ShapeBadge(shape: .cookie, size: 44, container: container) {
                    if let n = apiNumber {
                        Text(n).font(M3Type.flex(22, weight: 850, width: 70)).foregroundStyle(content)
                    } else {
                        M3Icon(.science, size: 22).foregroundStyle(content)
                    }
                }
            } else {
                M3ShapeBadge(shape: .flower, size: 44, container: container) { M3Icon(toolSymbol, size: 22).foregroundStyle(content) }
            }
        }
    }

    /// "Android API 37.2-ext25" shows 37. A canary group ("Android CANARY Preview 20260909") has no API number
    /// that fits the badge, so it gets an icon instead.
    private var apiNumber: String? {
        let digits = group.title.drop { !$0.isNumber }.prefix { $0.isNumber }
        return digits.isEmpty || digits.count > 3 ? nil : String(digits)
    }

    private var toolSymbol: M3Symbol {
        let t = group.title.lowercased()
        if t.contains("emulator") { return .phone }
        if t.contains("build-tools") { return .build }
        if t.contains("command-line") { return .terminal }
        if t.contains("platform-tools") { return .terminal }
        if t.contains("extras") { return .cleaning }
        if t.contains("cmake") || t.contains("ndk") { return .science }
        return .inventory
    }
}

struct PackageRow: View {
    @EnvironmentObject var m: AppModel
    let entry: CatalogEntry
    let compact: Bool

    private var isImage: Bool { entry.path.hasPrefix("system-images") }

    var body: some View {
        let want = m.desired(entry)
        let changing = m.pending[entry.id] != nil || m.pendingUpdates.contains(entry.id)
        HStack(spacing: 8) {
            Toggle(isOn: Binding(get: { want }, set: { _ in m.toggle(entry) })) { Text(entry.title) }
                .toggleStyle(M3CheckboxStyle()).labelsHidden().disabled(m.busy)
                .accessibilityLabel(entry.title)
            if isImage { M3Icon(.devices, size: 18).foregroundStyle(M3.onSurfaceVariant) }
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.title).font(M3Type.bodyLarge).foregroundStyle(M3.onSurface).lineLimit(2)
                if !compact { Text(entry.path).font(M3Type.mono(11)).foregroundStyle(M3.onSurfaceVariant).lineLimit(1).truncationMode(.middle) }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Text(entry.version).font(M3Type.mono(12)).foregroundStyle(M3.onSurfaceVariant).frame(width: compact ? 64 : 96, alignment: .trailing)
            statusView.frame(width: compact ? 128 : 200, alignment: .leading)
            Text(entry.installed.map { DiskSize.format($0.sizeBytes) } ?? "").font(M3Type.mono(12)).foregroundStyle(M3.onSurfaceVariant)
                .frame(width: compact ? 64 : 72, alignment: .trailing)
        }
        .padding(.leading, isImage ? 24 : 4).padding(.trailing, 8).frame(minHeight: 52)
        .background(RoundedRectangle(cornerRadius: M3Radius.m, style: .continuous).fill(changing ? M3.primaryContainer.opacity(0.35) : M3.surfaceContainerLow.opacity(0.6)))
    }

    @ViewBuilder private var statusView: some View {
        if let upd = entry.updateTo {
            let queued = m.pendingUpdates.contains(entry.id)
            let stack = Group {
                M3StatusChip(text: "Update: \(upd)", tone: .warn)
                M3Button(title: queued ? "Queued" : "Update", kind: queued ? .tonal : .outlined, compact: true) {
                    if queued { m.pendingUpdates.remove(entry.id) } else { m.pendingUpdates.insert(entry.id) }
                }.disabled(m.busy)
            }
            if compact { VStack(alignment: .leading, spacing: 4) { stack } } else { HStack(spacing: 6) { stack } }
        } else if entry.obsolete {
            M3StatusChip(text: "Installed (obsolete)", tone: .warn)
        } else if m.pending[entry.id] == true {
            M3StatusChip(text: "Will install", tone: .primary)
        } else if m.pending[entry.id] == false {
            M3StatusChip(text: "Will remove", tone: .error)
        } else {
            M3StatusChip(text: entry.isInstalled ? "Installed" : "Not installed", tone: entry.isInstalled ? .ok : .neutral)
        }
    }
}

struct UpdateSitesView: View {
    @EnvironmentObject var m: AppModel

    private func tone(_ c: Channel) -> (container: Color, content: Color, badge: M3Badge, symbol: M3Symbol) {
        switch c {
        case .stable: return (M3.okContainer, M3.onOkContainer, .cookie, .verified)
        case .beta: return (M3.primaryContainer, M3.onPrimaryContainer, .clover, .science)
        case .canary: return (M3.tertiaryContainer, M3.onTertiaryContainer, .flower, .upgrade)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    M3Icon(.info, size: 24).foregroundStyle(M3.primary)
                    Text("These channels are consulted for installing and updating SDK platforms and tools. The Android CLI owns the list, so it is read-only here.")
                        .font(M3Type.bodyMedium).foregroundStyle(M3.onSurface)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20).padding(.vertical, 14).m3Surface(M3.surfaceContainerHigh, radius: M3Radius.l)
                HStack(spacing: 12) {
                    ForEach(Channel.allCases, id: \.self) { c in channelTile(c) }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Source").font(M3Type.titleSmall).foregroundStyle(M3.onSurface)
                    Text(verbatim: "https://dl.google.com/android/repository (through android sdk list --all)").font(M3Type.mono(13)).foregroundStyle(M3.onSurfaceVariant)
                        .textSelection(.enabled)
                }
                .padding(20).frame(maxWidth: .infinity, alignment: .leading).m3Surface(M3.surfaceContainer, radius: M3Radius.l)
                Text("Beta and Canary packages are shown in SDK Platforms and SDK Tools when you pick them in the Include control at the top of those tabs.")
                    .font(M3Type.bodyMedium).foregroundStyle(M3.onSurfaceVariant)
            }
        }
    }

    private func channelTile(_ c: Channel) -> some View {
        let t = tone(c)
        let listed = m.available.filter { $0.channel == c }.count
        let installed = m.catalog.filter { $0.isInstalled && $0.channel == c }.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                M3ShapeBadge(shape: t.badge, size: 44, container: t.content.opacity(0.9)) { M3Icon(t.symbol, size: 22).foregroundStyle(t.container) }
                Spacer()
                Text("CLI flag").font(M3Type.labelMedium).foregroundStyle(t.content.opacity(0.8))
                Text(c.installFlag ?? "none").font(M3Type.mono(13)).foregroundStyle(t.content)
                    .padding(.horizontal, 10).frame(height: 28).background(Capsule().fill(t.content.opacity(0.16)))
            }
            Text(c.title).font(M3Type.titleLarge).foregroundStyle(t.content)
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text("\(listed)").font(M3Type.flex(80, weight: 900, width: 62)).foregroundStyle(t.content)
                Text("Packages listed").font(M3Type.titleSmall).foregroundStyle(t.content)
            }
            HStack(spacing: 8) {
                Text("\(installed)").font(M3Type.titleMedium).foregroundStyle(t.content)
                    .frame(minWidth: 28, minHeight: 28).background(Circle().fill(t.content.opacity(0.16)))
                Text("Installed").font(M3Type.bodyLarge).foregroundStyle(t.content)
            }
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading).m3Surface(t.container, radius: 28)
        .accessibilityElement(children: .combine)
    }
}
