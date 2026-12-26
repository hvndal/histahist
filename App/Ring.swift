import HistaclockCore
import SwiftUI

extension Band {
    var ringColor: Color {
        switch self {
        case .fresh: Color(light: 0x1F7A45, dark: 0x6FD597)
        case .soon: Color(light: 0xB25E00, dark: 0xF5B256)
        case .toss: Color(light: 0xB3261E, dark: 0xFF8A80)
        case .frozen: Color(light: 0x1D6FA5, dark: 0x7CC4F2)
        }
    }
}

/// The freshness ring, Histaclock's mark. It fills as a dish's clock runs; the symbol repeats the state.
struct FreshnessRing: View {
    let level: Double
    let band: Band
    var size: CGFloat = 56

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let side = size * min(scale, 1.4)
        let line = side * 0.13
        ZStack {
            Circle().stroke(band.ringColor.opacity(0.18), lineWidth: line)
            Circle().trim(from: 0, to: max(0.03, min(level, 1)))
                .stroke(band.ringColor, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: band.badge.symbol)
                .font(.system(size: side * 0.32, weight: .bold))
                .foregroundStyle(band.ringColor)
        }
        .padding(line / 2)
        .frame(width: side, height: side)
        .animation(reduceMotion ? nil : .spring(duration: 0.7), value: level)
        .accessibilityElement()
        .accessibilityLabel(band == .frozen ? String(localized: "Frozen tub")
            : String(localized: "Tub, clock \(level.formatted(.percent.precision(.fractionLength(0)))) full"))
    }
}

extension FreshnessRing {
    init(reading: ClockReading, size: CGFloat = 56) {
        self.init(level: reading.fillLevel, band: reading.band, size: size)
    }
}

/// The logo: an open ring with the point where the clock has got to.
struct BrandMark: View {
    var size: CGFloat = 96

    var body: some View {
        let line = size * 0.14
        ZStack {
            Circle().trim(from: 0, to: 0.72)
                .stroke(Color.brand, style: StrokeStyle(lineWidth: line, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle().fill(Color(light: 0xE8962E, dark: 0xF5B256))
                .frame(width: line * 1.15, height: line * 1.15)
                .offset(y: -(size - line) / 2)
                .rotationEffect(.degrees(-50))
        }
        .padding(line / 2)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
