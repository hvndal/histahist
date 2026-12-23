import HistaclockCore
import SwiftUI

struct CheckInView: View {
    @Environment(Store.self) private var store
    @State private var factors: Set<String> = []
    @State private var flare = false
    private let options = ["Poor sleep", "Stress", "Period", "Night shift", "Alcohol", "Fragrance"]

    var body: some View {
        Group {
            // The food eaten is deliberately not shown, so it can't steer the answer.
            Text("How do you feel right now?").font(.title2.weight(.semibold))
            Text("Anything else going on? Pick these first.").font(.footnote.weight(.semibold)).foregroundStyle(Color.muted)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120))], alignment: .leading) {
                ForEach(options, id: \.self) { option in
                    Chip(label: option, selected: factors.contains(option)) { factors.formSymmetricDifference([option]) }
                }
            }
            ForEach(Mood.allCases, id: \.self) { mood in
                Button(mood.label) { log(mood) }.buttonStyle(SecondaryButton())
            }
        }
        .page("Check in")
        .fullScreenCover(isPresented: $flare) {
            VStack(spacing: 20) {
                Text("Flare logged.").font(.title2.weight(.semibold))
                Text("Rest. We won't ask anything else today.")
                Button("Close") { flare = false }.buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(0x0B1210))
            .foregroundStyle(Color(0xC9D3CF))
            .tint(Color(0xC9D3CF))
        }
    }

    private func log(_ mood: Mood) {
        store.update(mood == .flare ? nil : "Logged: \(mood.label.lowercased()).") {
            $0.checkIns.append(CheckIn(date: .now, mood: mood, factors: factors.sorted()))
        }
        factors = []
        flare = mood == .flare
    }
}
