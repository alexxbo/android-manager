import AppKit
import SwiftUI

// MARK: Buttons

/// A capsule outline built as a filled ring. A stroked capsule renders with stray vertical edges at its ends
/// when the window is captured for the snapshot driver, so the outline is filled instead.
struct CapsuleRing: Shape {
    var width: CGFloat
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addPath(Capsule().path(in: rect))
        p.addPath(Capsule().path(in: rect.insetBy(dx: width, dy: width)))
        return p
    }
}

enum M3ButtonKind { case filled, tonal, outlined, text }

/// M3 common button: a 40 pt pill with a state layer. A button with the destructive role takes the error colours.
struct M3ButtonStyle: ButtonStyle {
    var kind: M3ButtonKind = .filled
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        StyledBody(configuration: configuration, kind: kind, compact: compact)
    }

    struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        let kind: M3ButtonKind
        let compact: Bool
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused
        @State private var hovering = false

        private var destructive: Bool { configuration.role == .destructive }

        private var container: Color {
            switch kind {
            case .filled: return destructive ? M3.error : M3.primary
            case .tonal: return destructive ? M3.errorContainer : M3.secondaryContainer
            case .outlined, .text: return .clear
            }
        }
        private var content: Color {
            switch kind {
            case .filled: return destructive ? M3.onError : M3.onPrimary
            case .tonal: return destructive ? M3.onErrorContainer : M3.onSecondaryContainer
            case .outlined, .text: return destructive ? M3.error : M3.primary
            }
        }

        var body: some View {
            configuration.label
                .font(M3Type.labelLarge)
                .foregroundStyle(enabled ? content : M3.onSurface.opacity(0.38))
                .padding(.horizontal, compact ? 14 : 24)
                .frame(height: compact ? 32 : 40)
                .background(Capsule().fill(enabled ? container : (kind == .filled || kind == .tonal ? M3.onSurface.opacity(0.12) : .clear)))
                .overlay(Capsule().fill(content.opacity(stateOpacity)))
                .background(kind == .outlined ? CapsuleRing(width: 1).fill(enabled ? M3.outline : M3.onSurface.opacity(0.12), style: FillStyle(eoFill: true)) : nil)
                .overlay { if focused && enabled { CapsuleRing(width: 2).fill(M3.secondary, style: FillStyle(eoFill: true)).padding(-3) } }
                .contentShape(Capsule())
                .onHover { hovering = $0 }
        }

        private var stateOpacity: Double {
            guard enabled else { return 0 }
            return configuration.isPressed ? M3State.pressed : (hovering ? M3State.hover : 0)
        }
    }
}

/// A button with an optional leading symbol, in one of the four M3 common-button kinds.
struct M3Button: View {
    let title: String
    var icon: M3Symbol?
    var kind: M3ButtonKind = .filled
    var role: ButtonRole?
    var compact = false
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 8) {
                if let icon { M3Icon(icon, size: 18) }
                Text(title)
            }
        }
        .buttonStyle(M3ButtonStyle(kind: kind, compact: compact))
        .focusEffectDisabled()
    }
}

/// A 40 pt round icon button with a state layer. The label is read by VoiceOver.
struct M3IconButton: View {
    let symbol: M3Symbol
    let label: String
    var tint: Color = M3.onSurfaceVariant
    let action: () -> Void

    var body: some View {
        Button(action: action) { M3Icon(symbol, size: 24).foregroundStyle(tint) }
            .buttonStyle(M3IconButtonStyle())
            .focusEffectDisabled()
            .accessibilityLabel(label)
            .help(label)
    }
}

struct M3IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }

    struct StyledBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused
        @State private var hovering = false
        var body: some View {
            configuration.label
                .frame(width: 40, height: 40)
                .overlay(Circle().fill(M3.onSurface.opacity(enabled ? (configuration.isPressed ? M3State.pressed : (hovering ? M3State.hover : 0)) : 0)))
                .overlay(Circle().stroke(focused && enabled ? M3.secondary : .clear, lineWidth: 3))
                .opacity(enabled ? 1 : 0.38)
                .contentShape(Circle())
                .onHover { hovering = $0 }
        }
    }
}

/// The extended FAB: 56 pt tall, 16 pt corners. Apply uses the custom green (ok) colour roles, as the Balanced design draws it.
struct M3ExtendedFAB: View {
    let title: String
    let icon: M3Symbol
    var container: Color = M3.ok
    var content: Color = M3.onOk
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                M3Icon(icon, size: 24)
                Text(title).font(M3Type.titleMedium)
            }
            .padding(.horizontal, 20)
        }
        .buttonStyle(FABStyle(container: container, content: content))
        .focusEffectDisabled()
    }

    private struct FABStyle: ButtonStyle {
        let container: Color
        let content: Color
        func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration, container: container, content: content) }

        struct StyledBody: View {
            let configuration: ButtonStyleConfiguration
            let container: Color
            let content: Color
            @Environment(\.isEnabled) private var enabled
            @Environment(\.isFocused) private var focused
            @State private var hovering = false
            var body: some View {
                let shape = RoundedRectangle(cornerRadius: M3Radius.l, style: .continuous)
                configuration.label
                    .foregroundStyle(enabled ? content : M3.onSurface.opacity(0.38))
                    .frame(height: 56)
                    .background(shape.fill(enabled ? container : M3.onSurface.opacity(0.12)))
                    .overlay(shape.fill(content.opacity(enabled ? (configuration.isPressed ? M3State.pressed : (hovering ? M3State.hover : 0)) : 0)))
                    .overlay(shape.stroke(focused && enabled ? M3.secondary : .clear, lineWidth: 3).padding(-3))
                    .shadow(color: .black.opacity(enabled ? 0.25 : 0), radius: 6, y: 3)
                    .contentShape(shape)
                    .onHover { hovering = $0 }
            }
        }
    }
}

// MARK: Selection controls

/// M3 checkbox: an 18 pt box with 2 pt corners inside a 40 pt state-layer target.
struct M3CheckboxStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }

    struct StyledBody: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused
        @State private var hovering = false

        var body: some View {
            Button { configuration.isOn.toggle() } label: {
                ZStack {
                    Circle().fill((configuration.isOn ? M3.primary : M3.onSurface).opacity(hovering && enabled ? M3State.hover : 0)).frame(width: 40, height: 40)
                    RoundedRectangle(cornerRadius: 2).fill(configuration.isOn ? M3.primary : .clear)
                        .overlay(RoundedRectangle(cornerRadius: 2).stroke(configuration.isOn ? .clear : M3.onSurfaceVariant, lineWidth: 2))
                        .frame(width: 18, height: 18)
                    if configuration.isOn { M3Icon(.check, size: 16).foregroundStyle(M3.onPrimary).fontWeight(.bold) }
                    Circle().stroke(focused && enabled ? M3.secondary : .clear, lineWidth: 3).frame(width: 40, height: 40)
                }
                .frame(width: 40, height: 40)
                .opacity(enabled ? 1 : 0.38)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .onHover { hovering = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(configuration.isOn ? "checked" : "unchecked")
        }
    }
}

/// M3 switch: a 52 x 32 track with a thumb that grows when on.
struct M3SwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }

    struct StyledBody: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused

        var body: some View {
            Button { configuration.isOn.toggle() } label: {
                HStack(spacing: 16) {
                    configuration.label.font(M3Type.bodyMedium).foregroundStyle(M3.onSurface).multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                        Capsule().fill(configuration.isOn ? M3.primary : M3.surfaceContainerHighest)
                            .overlay(Capsule().stroke(configuration.isOn ? .clear : M3.outline, lineWidth: 2))
                            .frame(width: 52, height: 32)
                        Circle().fill(configuration.isOn ? M3.onPrimary : M3.outline)
                            .frame(width: configuration.isOn ? 24 : 16, height: configuration.isOn ? 24 : 16)
                            .padding(.horizontal, configuration.isOn ? 4 : 8)
                    }
                    .overlay(Capsule().stroke(focused ? M3.secondary : .clear, lineWidth: 3).padding(-3))
                    .animation(.easeOut(duration: 0.2), value: configuration.isOn)
                }
                .opacity(enabled ? 1 : 0.38)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(configuration.isOn ? "on" : "off")
        }
    }
}

/// M3 filter chip: outlined when off, secondary container with a check when on.
struct M3FilterChipStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View { StyledBody(configuration: configuration) }

    struct StyledBody: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isFocused) private var focused
        @State private var hovering = false
        var body: some View {
            let on = configuration.isOn
            Button { configuration.isOn.toggle() } label: {
                HStack(spacing: 8) {
                    if on { M3Icon(.check, size: 18) }
                    configuration.label
                }
                .font(M3Type.labelLarge)
                .foregroundStyle(on ? M3.onSecondaryContainer : M3.onSurfaceVariant)
                .padding(.horizontal, 16)
                .frame(height: 32)
                .background(RoundedRectangle(cornerRadius: M3Radius.s).fill(on ? M3.secondaryContainer : .clear))
                .overlay(RoundedRectangle(cornerRadius: M3Radius.s).fill(M3.onSurface.opacity(hovering ? M3State.hover : 0)))
                .overlay(RoundedRectangle(cornerRadius: M3Radius.s).stroke(on ? .clear : M3.outline, lineWidth: 1))
                .overlay(RoundedRectangle(cornerRadius: M3Radius.s).stroke(focused ? M3.secondary : .clear, lineWidth: 3).padding(-3))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusEffectDisabled()
            .onHover { hovering = $0 }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(on ? "on" : "off")
        }
    }
}

/// The connected button group of M3 Expressive, used for the channel choice. The selected segment is a primary-container pill.
struct M3ButtonGroup<Value: Hashable>: View {
    let options: [Value]
    @Binding var selection: Value
    let title: (Value) -> String

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.self) { o in
                let on = o == selection
                Button { selection = o } label: {
                    HStack(spacing: 8) {
                        if on { M3Icon(.check, size: 18) }
                        Text(title(o)).lineLimit(1).fixedSize()
                    }
                    .font(M3Type.labelLarge)
                    .foregroundStyle(on ? M3.onPrimaryContainer : M3.onSurface)
                    .padding(.horizontal, 20)
                    .frame(height: 40)
                    .background(Capsule().fill(on ? M3.primaryContainer : M3.surfaceContainerHigh))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .focusEffectDisabled()
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}

// MARK: Text field

/// M3 outlined text field with the label cut into the outline.
struct M3OutlinedField<Content: View>: View {
    let label: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .font(M3Type.bodyLarge)
            .foregroundStyle(M3.onSurface)
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: M3Radius.xs).stroke(M3.outline, lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Text(label).font(M3Type.bodySmall).foregroundStyle(M3.onSurfaceVariant)
                    .padding(.horizontal, 4).background(M3.surfaceContainerLow)
                    .offset(x: 12, y: -8)
            }
            .padding(.top, 8)
    }
}

// MARK: Chips and badges

enum M3Tone { case neutral, ok, warn, error, primary

    var container: Color {
        switch self {
        case .neutral: return M3.surfaceContainerHighest
        case .ok: return M3.okContainer
        case .warn: return M3.warnContainer
        case .error: return M3.errorContainer
        case .primary: return M3.primaryContainer
        }
    }
    var content: Color {
        switch self {
        case .neutral: return M3.onSurfaceVariant
        case .ok: return M3.onOkContainer
        case .warn: return M3.onWarnContainer
        case .error: return M3.onErrorContainer
        case .primary: return M3.onPrimaryContainer
        }
    }
}

struct M3StatusChip: View {
    let text: String
    var tone: M3Tone = .neutral
    var body: some View {
        Text(text).font(M3Type.labelMedium).foregroundStyle(tone.content)
            .padding(.horizontal, 12).frame(height: 24)
            .background(Capsule().fill(tone.container))
    }
}

/// An expressive badge: a shape in a container colour with a number or an icon in it.
struct M3ShapeBadge<Inner: View>: View {
    var shape: M3Badge = .cookie
    var size: CGFloat = 44
    var container: Color = M3.surfaceContainerHighest
    @ViewBuilder var inner: () -> Inner
    var body: some View {
        ZStack {
            shape.shape.fill(container)
            inner()
        }
        .frame(width: size, height: size)
    }
}

// MARK: Surfaces

extension View {
    func m3Surface(_ color: Color, radius: CGFloat = M3Radius.l) -> some View {
        background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(color))
    }
}

/// A banner for problems the user can act on, such as a missing CLI or emulator.
struct M3Banner<Actions: View>: View {
    let message: String
    var tone: M3Tone = .warn
    @ViewBuilder var actions: () -> Actions
    var body: some View {
        HStack(spacing: 12) {
            M3Icon(.warning, size: 24).foregroundStyle(tone.content)
            Text(message).font(M3Type.bodyMedium).foregroundStyle(tone.content).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            actions()
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .m3Surface(tone.container)
        .accessibilityElement(children: .contain)
    }
}

// MARK: Progress

struct M3CircularProgress: View {
    var size: CGFloat = 20
    @State private var spin = false
    var body: some View {
        Circle().trim(from: 0.1, to: 0.75)
            .stroke(M3.primary, style: StrokeStyle(lineWidth: size / 7, lineCap: .round))
            .frame(width: size, height: size)
            .rotationEffect(.degrees(spin ? 360 : 0))
            .onAppear { withAnimation(.linear(duration: 1).repeatForever(autoreverses: false)) { spin = true } }
            .accessibilityLabel("Working")
    }
}

/// The wavy indeterminate progress bar of M3 Expressive. It moves only when Reduce Motion is off.
struct M3WaveProgress: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { ctx in
            let phase = reduceMotion ? 0 : CGFloat(ctx.date.timeIntervalSinceReferenceDate * 4)
            WaveLine(amplitude: 3, wavelength: 24, phase: -phase)
                .stroke(M3.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(height: 12)
        }
        .accessibilityLabel("Running")
    }
}
