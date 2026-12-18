import AndroidManagerCore
import SwiftUI

struct OperationSheet: View {
    @EnvironmentObject var m: AppModel
    let op: Operation

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(op.title).font(.title2.weight(.semibold))
            switch m.phase {
            case .confirm: confirm
            case .running: running
            case .finished(let msg, let ok): finished(msg, ok)
            }
        }
        .padding(22)
        .frame(width: 640)
        .interactiveDismissDisabled()
    }

    private var confirm: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !op.items.isEmpty {
                List(op.items) { i in
                    HStack {
                        VStack(alignment: .leading) { Text(i.name); Text(i.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1) }
                        Spacer()
                        Text(i.size.map { DiskSize.format($0) } ?? "size unknown").foregroundStyle(.secondary)
                    }
                }.frame(height: min(260, CGFloat(op.items.count) * 46 + 12))
                let known = op.items.compactMap(\.size).reduce(0, +)
                if known > 0 { Text("Total: \(DiskSize.format(known))").fontWeight(.medium) }
            }
            if let n = op.note { Text(n).font(.callout).foregroundStyle(.secondary) }
            if let o = op.option { Toggle(o.label, isOn: $m.optionOn) }
            HStack {
                Spacer()
                Button("Cancel") { m.closeOperation() }.keyboardShortcut(.cancelAction)
                Button(op.verb) { m.run() }.keyboardShortcut(.defaultAction)
                    .tint(op.danger ? .red : .accentColor).buttonStyle(.borderedProminent)
            }
        }
    }

    private var running: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack { ProgressView().controlSize(.small); Text("Running…") }
            LogView()
            HStack { Spacer(); Button("Cancel") { m.cancelRun() } }
        }
    }

    private func finished(_ msg: String, _ ok: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(msg, systemImage: ok ? "checkmark.circle.fill" : "xmark.octagon.fill").foregroundStyle(ok ? .green : .red)
            if !m.log.isEmpty { LogView() }
            HStack { Spacer(); Button("Close") { m.closeOperation() }.keyboardShortcut(.defaultAction) }
        }
    }
}

struct LogView: View {
    @EnvironmentObject var m: AppModel
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(m.log.enumerated()), id: \.offset) { i, l in
                        Text(l).font(.system(size: 11, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading).id(i)
                    }
                }.padding(8)
            }
            .frame(height: 200)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.35)))
            .onChange(of: m.log.count) { _, c in proxy.scrollTo(c - 1) }
        }
    }
}
