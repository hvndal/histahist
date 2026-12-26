import AppIntents
import HistaclockCore
import SwiftUI

extension Mood {
    var emoji: String {
        switch self {
        case .fine: "😊"
        case .off: "😕"
        case .flare: "😣"
        }
    }
    var gradient: LinearGradient {
        let colors: [Color] = switch self {
        case .fine: [Color(0x14705A), Color(0x0E5C74)]
        case .off: [Color(0x9A5200), Color(0x8A3B12)]
        case .flare: [Color(0x5B3A8E), Color(0x33265E)]
        }
        return LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing)
    }
}

struct Bouncy: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.6), value: configuration.isPressed)
    }
}

/// The last seven days at a glance.
private struct WeekStrip: View {
    @Environment(Store.self) private var store

    var body: some View {
        HStack {
            ForEach((0..<7).reversed(), id: \.self) { back in
                let day = Calendar.current.date(byAdding: .day, value: -back, to: .now) ?? .now
                let mood = store.journal.worstMood(on: day)
                VStack(spacing: 6) {
                    Text(day.formatted(.dateTime.weekday(.narrow))).font(.caption.weight(.bold))
                    Text(mood?.emoji ?? "·").font(.title2).frame(height: 30)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement()
                .accessibilityLabel(day.formatted(.dateTime.weekday(.wide)) + ", " + (mood?.label ?? "–"))
            }
        }
        .card()
    }
}

struct CheckInView: View {
    @Environment(Store.self) private var store
    @State private var factors: Set<String> = []
    @State private var flare = false

    /// Saved ids with the words to show for them.
    private var options: [(id: String, label: String)] {
        BuiltInFactor.allCases.map { ($0.rawValue, $0.label) }
            + store.journal.customFactors.map { (Factor.custom($0), $0) }
    }

    var body: some View {
        Group {
            // The food eaten is deliberately not shown, so it can't steer the answer.
            WeekStrip()
            Text(String(localized: "Anything else going on? Pick these first.")).sectionHeading()
            FlowLayout {
                ForEach(options, id: \.id) { option in
                    Chip(label: option.label, selected: factors.contains(option.id)) {
                        factors.formSymmetricDifference([option.id])
                    }
                }
            }
            NavigationLink { FactorsView() } label: {
                Label(String(localized: "Add or remove your own"), systemImage: "plus.circle")
                    .font(.subheadline.weight(.bold)).frame(minHeight: 44)
            }
            Text(String(localized: "Then tap how you feel.")).sectionHeading()
            ForEach(Mood.allCases, id: \.self) { mood in
                Button { log(mood) } label: {
                    HStack(spacing: Space.large) {
                        Text(mood.emoji).font(.system(size: 44)).accessibilityHidden(true)
                        Text(mood.label).font(.title2.weight(.bold)).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22).padding(.vertical, 14)
                    .background(mood.gradient, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                }
                .buttonStyle(Bouncy())
            }
            SiriTipView(intent: CheckInIntent())
        }
        .page(String(localized: "Check in"), heading: String(localized: "How do you feel right now?"))
        .fullScreenCover(isPresented: $flare) { FlareView() }
    }

    private func log(_ mood: Mood) {
        // Only keep factors that are still offered.
        let picked = factors.intersection(options.map(\.id)).sorted()
        // A flare gets no toast and no success haptic.
        let saved = store.update(mood == .flare ? nil : String(localized: "Check-in saved."), haptic: mood != .flare) {
            $0.checkIns.append(CheckIn(date: .now, mood: mood, factors: picked))
        }
        guard saved else { return }
        factors = []
        flare = mood == .flare
    }
}

/// Quiet and dark on purpose: no motion, nothing more to answer.
private struct FlareView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: Space.page) {
                Text(String(localized: "Flare logged.")).font(.title2.weight(.semibold)).accessibilityAddTraits(.isHeader)
                Text(String(localized: "Rest. We won't ask anything else today."))
                Text(String(localized: "If you feel seriously unwell or have trouble breathing, call your emergency number."))
                    .font(.footnote)
                Button(String(localized: "Close")) { dismiss() }.buttonStyle(.bordered).controlSize(.large)
            }
            .multilineTextAlignment(.center)
            .padding(32)
            .containerRelativeFrame(.vertical, alignment: .center)
            .frame(maxWidth: .infinity)
        }
        .background(Color(0x0B1210))
        .foregroundStyle(Color(0xC9D3CF))
        .tint(Color(0xC9D3CF))
        .fontDesign(.rounded)
        .preferredColorScheme(.dark)
    }
}

struct FactorsView: View {
    @Environment(Store.self) private var store
    @State private var newFactor = ""

    var body: some View {
        Group {
            Text(String(localized: "Your own factors appear beside the built-in ones. Removing one keeps it in past check-ins."))
                .font(.subheadline)
            ForEach(store.journal.customFactors, id: \.self) { name in
                HStack {
                    Text(name).frame(maxWidth: .infinity, alignment: .leading)
                    Button(role: .destructive) {
                        store.update { $0.removeCustomFactor(name) }
                    } label: {
                        Image(systemName: "trash").frame(minWidth: 44, minHeight: 44)
                    }
                    .accessibilityLabel(String(localized: "Remove \(name)"))
                }
                .card()
            }
            HStack {
                TextField(String(localized: "New factor"), text: $newFactor).onSubmit(add)
                Button(String(localized: "Add"), action: add).frame(minWidth: 44, minHeight: 44)
            }
            .card()
        }
        .page(String(localized: "Your factors"))
    }

    private func add() {
        store.update { $0.addCustomFactor(newFactor) }
        newFactor = ""
    }
}
