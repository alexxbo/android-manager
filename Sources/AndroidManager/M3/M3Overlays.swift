import SwiftUI

// MARK: Menu

struct M3MenuItem: Identifiable {
    let id = UUID()
    var title: String
    var symbol: M3Symbol?
    /// Non-nil makes the row a checkable item, such as "Always cold boot".
    var checked: Bool?
    var enabled = true
    var destructive = false
    var dividerAbove = false
    let action: () -> Void
}

/// One in-window menu at a time. The overlay sits above the whole window, so a menu can extend past a row's edge.
@MainActor
final class M3MenuState: ObservableObject {
    struct Presented { let items: [M3MenuItem]; let anchor: CGRect }
    @Published var presented: Presented?
    /// Test hook: each menu button registers what pressing it does, so the snapshot driver can open one without a pointer.
    var triggers: [String: () -> Void] = [:]
    func show(_ items: [M3MenuItem], anchor: CGRect) { presented = Presented(items: items, anchor: anchor) }
    func close() { presented = nil }
}

private struct AnchorKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) { value = nextValue() }
}

/// The button that opens an M3 menu from its own frame. `items` is read when the button is pressed.
struct M3MenuButton: View {
    @EnvironmentObject private var menu: M3MenuState
    var id: String = ""
    let symbol: M3Symbol
    let label: String
    let items: () -> [M3MenuItem]
    @State private var anchor: CGRect = .zero

    var body: some View {
        M3IconButton(symbol: symbol, label: label) { menu.show(items(), anchor: anchor) }
            .background(GeometryReader { g in Color.clear.preference(key: AnchorKey.self, value: g.frame(in: .named("m3root"))) })
            .onPreferenceChange(AnchorKey.self) { anchor = $0 }
            .onChange(of: anchor, initial: true) { _, a in menu.triggers[id] = { menu.show(items(), anchor: a) } }
            .accessibilityAddTraits(.isButton)
    }
}

struct M3MenuOverlay: View {
    @ObservedObject var state: M3MenuState
    let presented: M3MenuState.Presented
    let rootSize: CGSize
    @FocusState private var focused: UUID?

    private let width: CGFloat = 248
    private var height: CGFloat { presented.items.reduce(16) { $0 + 48 + ($1.dividerAbove ? 9 : 0) } }

    private var origin: CGPoint {
        let a = presented.anchor
        let x = min(max(8, a.maxX - width), rootSize.width - width - 8)
        let below = a.maxY + 4
        let y = below + height <= rootSize.height - 8 ? below : max(8, a.minY - height - 4)
        return CGPoint(x: x, y: y)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear.contentShape(Rectangle()).onTapGesture { state.close() }
            menu.offset(x: origin.x, y: origin.y)
            Button("Close menu") { state.close() }.keyboardShortcut(.cancelAction).opacity(0).frame(width: 0, height: 0).accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .transition(.opacity)
    }

    private var menu: some View {
        VStack(spacing: 0) {
            ForEach(presented.items) { item in
                if item.dividerAbove { Rectangle().fill(M3.outlineVariant).frame(height: 1).padding(.vertical, 4) }
                row(item)
            }
        }
        .padding(.vertical, 8)
        .frame(width: width)
        .background(RoundedRectangle(cornerRadius: M3Radius.m, style: .continuous).fill(M3.surfaceContainer))
        .shadow(color: .black.opacity(0.3), radius: 10, y: 4)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onKeyPress(.downArrow) { move(1); return .handled }
        .onKeyPress(.upArrow) { move(-1); return .handled }
        .onAppear { focused = presented.items.first { $0.enabled }?.id }
    }

    private func move(_ step: Int) {
        let enabled = presented.items.filter(\.enabled)
        guard !enabled.isEmpty else { return }
        let i = enabled.firstIndex { $0.id == focused } ?? (step > 0 ? -1 : enabled.count)
        focused = enabled[min(max(i + step, 0), enabled.count - 1)].id
    }

    private func row(_ item: M3MenuItem) -> some View {
        Button {
            state.close()
            item.action()
        } label: {
            HStack(spacing: 12) {
                Group {
                    if let on = item.checked { if on { M3Icon(.check, size: 20) } else { Color.clear } }
                    else if let s = item.symbol { M3Icon(s, size: 20) } else { Color.clear }
                }.frame(width: 20, height: 20)
                Text(item.title).font(M3Type.bodyLarge)
                Spacer(minLength: 0)
            }
            .foregroundStyle(item.destructive ? M3.error : M3.onSurface)
            .padding(.horizontal, 12)
            .frame(height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(MenuRowStyle())
        .focusEffectDisabled()
        .disabled(!item.enabled)
        .focusable(item.enabled)
        .focused($focused, equals: item.id)
        .accessibilityAddTraits(item.checked == true ? .isSelected : [])
    }

    private struct MenuRowStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }
        struct StyledBody: View {
            let configuration: ButtonStyleConfiguration
            @Environment(\.isEnabled) private var enabled
            @Environment(\.isFocused) private var focused
            @State private var hovering = false
            var body: some View {
                configuration.label
                    .opacity(enabled ? 1 : 0.38)
                    .background((focused || hovering || configuration.isPressed ? M3.onSurface.opacity(configuration.isPressed ? M3State.pressed : (focused ? M3State.focus : M3State.hover)) : .clear))
                    .onHover { hovering = $0 && enabled }
            }
        }
    }
}

// MARK: Dialog

/// An M3 dialog in the window: a scrim, a 28 pt panel, and VoiceOver treats it as modal. The caller disables and hides
/// the content behind it, which is what keeps Tab and VoiceOver inside the dialog.
struct M3Dialog<Content: View>: View {
    var symbol: M3Symbol?
    var tone: M3Tone = .primary
    let title: String
    var width: CGFloat = 560
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            M3.scrim.opacity(0.4).ignoresSafeArea().contentShape(Rectangle()).onTapGesture {}
            VStack(alignment: .leading, spacing: 16) {
                if let symbol {
                    M3ShapeBadge(shape: .cookie, size: 48, container: tone.container) {
                        M3Icon(symbol, size: 24).foregroundStyle(tone.content)
                    }
                }
                Text(title).font(M3Type.roboto(24)).foregroundStyle(M3.onSurface).fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                content()
            }
            .padding(24)
            .frame(width: width, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: M3Radius.xl, style: .continuous).fill(M3.surfaceContainerHigh))
            .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
            .accessibilityLabel(title)
        }
        .transition(.opacity)
    }
}
