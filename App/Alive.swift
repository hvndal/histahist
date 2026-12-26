import HistaclockCore
import SwiftUI

/// A picture for a dish, guessed from its name. It is decoration only and never carries state.
func foodEmoji(_ name: String) -> String {
    let lower = name.lowercased()
    let table: [(String, [String])] = [
        ("🍛", ["dal", "curry", "カレー"]), ("🌶️", ["chili", "chilli"]), ("🍝", ["pasta", "spaghetti", "noodle"]),
        ("🍗", ["chicken", "hähnchen", "pollo", "poulet", "チキン"]), ("🍚", ["rice", "risotto", "ご飯"]),
        ("🥣", ["soup", "stew", "broth", "suppe", "sopa", "soupe", "スープ"]), ("🥩", ["beef", "lamb", "pork"]),
        ("🐟", ["fish", "salmon", "tuna"]), ("🥗", ["salad", "veg"]), ("🥘", ["casserole", "paella"]),
    ]
    // "Chicken and rice soup" is a soup first.
    if ["soup", "suppe", "sopa", "soupe", "スープ"].contains(where: lower.contains) { return "🥣" }
    return table.first { $0.1.contains(where: lower.contains) }?.0 ?? "🍲"
}

/// A round jar of liquid that sloshes. The level is the clock; the colour repeats the state.
struct LiquidOrb: View {
    let level: Double
    let color: Color
    var emoji: String = ""
    var size: CGFloat = 160

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0.0

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            ZStack {
                Circle().fill(color.opacity(0.16))
                Wave(level: shown, phase: time * 1.6, height: 0.045).fill(color.opacity(0.45))
                Wave(level: shown, phase: -time * 2.3 + 2, height: 0.035).fill(color)
                Text(emoji).font(.system(size: size * 0.42))
                    .offset(y: reduceMotion ? 0 : sin(time * 1.8) * size * 0.025)
            }
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.7), lineWidth: size * 0.035))
        }
        .frame(width: size, height: size)
        .shadow(color: color.opacity(0.45), radius: size * 0.12, y: size * 0.06)
        .onAppear { withAnimation(reduceMotion ? nil : .spring(duration: 1.4, bounce: 0.35)) { shown = level } }
        .onChange(of: level) { _, new in withAnimation(reduceMotion ? nil : .spring) { shown = new } }
        .accessibilityHidden(true)
    }
}

struct Wave: Shape {
    var level: Double
    var phase: Double
    var height: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let base = rect.maxY - rect.height * min(max(level, 0.12), 0.94)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        for step in 0...40 {
            let x = Double(step) / 40
            path.addLine(to: CGPoint(x: rect.minX + rect.width * x,
                                     y: base + sin(x * .pi * 2 + phase) * rect.height * height))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Soft colour that drifts behind a page.
struct AliveBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drift = false

    var body: some View {
        ZStack {
            Color.page
            blob(Color(0x2BB8A3), x: drift ? -90 : -150, y: drift ? -300 : -360)
            blob(Color(0xFFA53C), x: drift ? 170 : 110, y: drift ? -180 : -260)
            blob(Color(0x8B7CF6), x: drift ? -120 : -60, y: drift ? 320 : 380)
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 7).repeatForever(autoreverses: true)) { drift = true }
        }
        .accessibilityHidden(true)
    }

    private func blob(_ color: Color, x: CGFloat, y: CGFloat) -> some View {
        Circle().fill(color.opacity(0.28)).frame(width: 320, height: 320).blur(radius: 70).offset(x: x, y: y)
    }
}

extension ClockReading {
    /// Whole hours in the fridge before the upper estimate or the 4-day limit is reached.
    var hoursLeft: Int {
        let byEstimate = (HistaClock.budget - high) / 1.25
        let byLimit = HistaClock.maxFridgeHours - fridgeHours
        return max(0, Int(min(byEstimate, byLimit).rounded(.down)))
    }

    var leftText: String {
        if band == .frozen { return band.label }
        if band == .toss { return band.label }
        return String(localized: "About \(hoursLeft) h left")
    }
}
