import HistaclockCore
import SwiftUI

/// The tub mascot, drawn on a 56 by 56 grid. The fill shows the clock; the face shows the state.
struct TubMascot: View {
    let level: Double
    let face: MascotFace
    let band: Band
    var size: CGFloat = 76

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    private static let line = Color(0x14201C)

    private var fill: Color {
        switch band {
        case .fresh: Color(0xA9CFA4)
        case .soon: Color(0xF2C66D)
        case .toss: Color(0xE9A08C)
        case .frozen: Color(0xA9D4EE)
        }
    }

    var body: some View {
        let side = size * min(scale, 1.4)
        let width = side * 2.5 / 56
        let stroke = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
        ZStack {
            TubBody().fill(Color(0xFFFFFF))
            Liquid(level: level).fill(fill).clipShape(TubBody())
            TubBody().stroke(Self.line, style: stroke)
            Lid().fill(fill)
            Lid().stroke(Self.line, style: stroke)
            Eyes(closed: face == .asleep || face == .quiet)
                .stroke(Self.line, style: stroke)
            Mouth(face: face).stroke(Self.line, style: stroke)
        }
        .frame(width: side, height: side)
        .animation(reduceMotion ? nil : .spring(duration: 0.7), value: level)
        .accessibilityElement()
        .accessibilityLabel(label)
    }

    private var label: String {
        if band == .frozen { return String(localized: "Frozen tub") }
        return String(localized: "Tub, clock \(level.formatted(.percent.precision(.fractionLength(0)))) full")
    }
}

extension TubMascot {
    init(reading: ClockReading, flareDay: Bool, size: CGFloat = 76) {
        self.init(level: reading.fillLevel, face: MascotFace(band: reading.band, flareDay: flareDay),
                  band: reading.band, size: size)
    }
}

private func grid(_ rect: CGRect, _ x: CGFloat, _ y: CGFloat) -> CGPoint {
    CGPoint(x: rect.minX + x / 56 * rect.width, y: rect.minY + y / 56 * rect.height)
}

private struct TubBody: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: grid(rect, 9, 17))
        path.addLine(to: grid(rect, 47, 17))
        path.addLine(to: grid(rect, 43, 49))
        path.addQuadCurve(to: grid(rect, 38, 53), control: grid(rect, 42, 53))
        path.addLine(to: grid(rect, 18, 53))
        path.addQuadCurve(to: grid(rect, 13, 49), control: grid(rect, 14, 53))
        path.closeSubpath()
        return path
    }
}

private struct Liquid: Shape {
    var level: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard level > 0 else { return path }
        let y = 50 - 30 * CGFloat(min(1, max(0.06, level)))
        path.move(to: grid(rect, 0, y))
        path.addQuadCurve(to: grid(rect, 28, y), control: grid(rect, 14, y - 4))
        path.addQuadCurve(to: grid(rect, 56, y), control: grid(rect, 42, y + 4))
        path.addLine(to: grid(rect, 56, 56))
        path.addLine(to: grid(rect, 0, 56))
        path.closeSubpath()
        return path
    }
}

private struct Lid: Shape {
    func path(in rect: CGRect) -> Path {
        let frame = CGRect(origin: grid(rect, 6, 9),
                           size: CGSize(width: rect.width * 44 / 56, height: rect.height * 8 / 56))
        return Path(roundedRect: frame, cornerRadius: rect.width * 4 / 56)
    }
}

private struct Eyes: Shape {
    let closed: Bool

    func path(in rect: CGRect) -> Path {
        var path = Path()
        for x: CGFloat in [21, 35] {
            if closed {
                path.move(to: grid(rect, x - 2.5, 31))
                path.addQuadCurve(to: grid(rect, x + 2.5, 31), control: grid(rect, x, 33.5))
            } else {
                // A very short stroke with a round cap draws a dot.
                for radius: CGFloat in [0.4, 1.2] {
                    let dot = CGRect(origin: grid(rect, x - radius, 31 - radius),
                                     size: CGSize(width: rect.width * radius * 2 / 56,
                                                  height: rect.height * radius * 2 / 56))
                    path.addEllipse(in: dot)
                }
            }
        }
        return path
    }
}

private struct Mouth: Shape {
    let face: MascotFace

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch face {
        case .happy:
            path.move(to: grid(rect, 22, 38))
            path.addQuadCurve(to: grid(rect, 34, 38), control: grid(rect, 28, 44))
        case .meh:
            path.move(to: grid(rect, 22, 40))
            path.addLine(to: grid(rect, 34, 40))
        case .worried:
            path.move(to: grid(rect, 22, 42))
            path.addQuadCurve(to: grid(rect, 34, 42), control: grid(rect, 28, 37))
        case .asleep, .quiet:
            path.move(to: grid(rect, 25, 40))
            path.addLine(to: grid(rect, 31, 40))
        }
        return path
    }
}
