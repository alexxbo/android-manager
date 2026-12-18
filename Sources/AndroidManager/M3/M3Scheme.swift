import AppKit
import SwiftUI

/// The Material Design 3 baseline scheme from seed #6750A4 (material-web tokens v0_192), light and dark.
/// Each role is a dynamic colour, so a view never asks which appearance is active and the window follows macOS.
enum M3 {
    static func dyn(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            NSColor(hex: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light)
        })
    }

    static let primary = dyn(0x6750A4, 0xD0BCFF)
    static let onPrimary = dyn(0xFFFFFF, 0x381E72)
    static let primaryContainer = dyn(0xEADDFF, 0x4F378B)
    static let onPrimaryContainer = dyn(0x21005D, 0xEADDFF)
    static let secondary = dyn(0x625B71, 0xCCC2DC)
    static let secondaryContainer = dyn(0xE8DEF8, 0x4A4458)
    static let onSecondaryContainer = dyn(0x1D192B, 0xE8DEF8)
    static let tertiary = dyn(0x7D5260, 0xEFB8C8)
    static let tertiaryContainer = dyn(0xFFD8E4, 0x633B48)
    static let onTertiaryContainer = dyn(0x31111D, 0xFFD8E4)
    static let error = dyn(0xB3261E, 0xF2B8B5)
    static let onError = dyn(0xFFFFFF, 0x601410)
    static let errorContainer = dyn(0xF9DEDC, 0x8C1D18)
    static let onErrorContainer = dyn(0x410E0B, 0xF9DEDC)
    static let surface = dyn(0xFEF7FF, 0x141218)
    static let surfaceContainerLowest = dyn(0xFFFFFF, 0x0F0D13)
    static let surfaceContainerLow = dyn(0xF7F2FA, 0x1D1B20)
    static let surfaceContainer = dyn(0xF3EDF7, 0x211F26)
    static let surfaceContainerHigh = dyn(0xECE6F0, 0x2B2930)
    static let surfaceContainerHighest = dyn(0xE6E0E9, 0x36343B)
    static let onSurface = dyn(0x1D1B20, 0xE6E0E9)
    static let onSurfaceVariant = dyn(0x49454F, 0xCAC4D0)
    static let outline = dyn(0x79747E, 0x938F99)
    static let outlineVariant = dyn(0xCAC4D0, 0x49454F)
    static let inverseSurface = dyn(0x322F35, 0xE6E0E9)
    static let inverseOnSurface = dyn(0xF5EFF7, 0x322F35)
    static let scrim = Color.black

    // Custom colours harmonized toward the seed (m3-tokens.json): ok for Installed, Running and Apply; warn for updates.
    static let ok = dyn(0x386A20, 0x9DD67F)
    static let onOk = dyn(0xFFFFFF, 0x0C3900)
    static let okContainer = dyn(0xB8F397, 0x21520A)
    static let onOkContainer = dyn(0x072100, 0xB8F397)
    static let warn = dyn(0x7C5800, 0xF5BF48)
    static let warnContainer = dyn(0xFFDEA6, 0x5D4200)
    static let onWarnContainer = dyn(0x271900, 0xFFDEA6)
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

/// M3 shape scale in points.
enum M3Radius {
    static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16, xl: CGFloat = 28
}

/// State layers: the content colour laid over the container at these opacities.
enum M3State {
    static let hover = 0.08, focus = 0.12, pressed = 0.12
}
