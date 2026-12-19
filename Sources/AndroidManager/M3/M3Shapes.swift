import SwiftUI

/// M3 Expressive shapes: a circle whose edge swells `lobes` times. depth is the swell as a fraction of the radius.
/// Few lobes with a deep swell give clovers and flowers; many lobes with a shallow one give the scalloped cookie badge.
struct ScallopShape: Shape {
    var lobes: Int
    var depth: CGFloat
    var rotation: Double = 0

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let base = outer / (1 + depth)
        let steps = 240
        var p = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let r = base * (1 + depth * CGFloat(cos(Double(lobes) * t + rotation)))
            let pt = CGPoint(x: c.x + r * CGFloat(cos(t - .pi / 2)), y: c.y + r * CGFloat(sin(t - .pi / 2)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// An irregular rounded blob, the decoration on the Disk tiles. Harmonics 2, 3 and 5 give a stable, soft outline.
struct BlobShape: Shape {
    var seed: Double = 0

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let steps = 240
        var p = Path()
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi
            let wobble = 0.14 * cos(2 * t + seed) + 0.10 * cos(3 * t + 2 * seed) + 0.05 * cos(5 * t + 3 * seed)
            let r = outer * CGFloat(0.84 + wobble)
            let pt = CGPoint(x: c.x + r * CGFloat(cos(t)), y: c.y + r * CGFloat(sin(t)))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// The wavy line of M3 Expressive progress and of a running device.
struct WaveLine: Shape {
    var amplitude: CGFloat = 4
    var wavelength: CGFloat = 28
    var phase: CGFloat = 0

    var animatableData: CGFloat {
        get { phase }
        set { phase = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let midY = rect.midY
        var x: CGFloat = 0
        while x <= rect.width {
            let y = midY + amplitude * CGFloat(sin(Double((x / wavelength) * 2 * .pi + phase)))
            if x == 0 { p.move(to: CGPoint(x: rect.minX, y: y)) } else { p.addLine(to: CGPoint(x: rect.minX + x, y: y)) }
            x += 1.5
        }
        return p
    }
}

/// The three badge shapes of the Balanced design, one per kind of row.
enum M3Badge {
    case cookie, clover, flower

    var shape: ScallopShape {
        switch self {
        case .cookie: return ScallopShape(lobes: 12, depth: 0.06)
        case .clover: return ScallopShape(lobes: 4, depth: 0.16, rotation: .pi / 4)
        case .flower: return ScallopShape(lobes: 8, depth: 0.09)
        }
    }
}

/// A five-point star, drawn because the bundled Material Symbols subset has no star glyph.
struct StarShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY + rect.height * 0.03)
        let outer = min(rect.width, rect.height) / 2, inner = outer * 0.45
        var p = Path()
        for i in 0..<10 {
            let r = i.isMultiple(of: 2) ? outer : inner
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
            i == 0 ? p.move(to: pt) : p.addLine(to: pt)
        }
        p.closeSubpath()
        return p
    }
}
