import HistaclockCore
import SwiftUI

struct BatchView: View {
    private enum Ended: String, CaseIterable {
        case now = "Just now", one = "1 h ago", three = "3 h ago", custom = "Set a time"
    }

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var ended = Ended.now
    @State private var customTime = Date.now
    @State private var cooling = Cooling.shallowTubs
    @State private var leftOut = 0.0
    @State private var fridgeTubs = 2
    @State private var freezerTubs = 0

    var body: some View {
        NavigationStack {
            Group {
                TextField("Dish name", text: $name).padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12))
                heading("Cooking ended")
                chips(Ended.allCases, \.rawValue, $ended)
                if ended == .custom {
                    DatePicker("Ended at", selection: $customTime, in: ...Date.now)
                }
                heading("How it cooled")
                chips(Cooling.allCases, \.label, $cooling)
                heading("Left out before the fridge")
                chips([0.0, 1, 2, 3], { $0 == 0 ? "None" : $0 > 2 ? "Over 2 h" : "About \(Int($0)) h" }, $leftOut)
                if leftOut > 2 {
                    Text("Food-safety guidance says to toss cooked food left out more than 2 hours.")
                        .font(.footnote).foregroundStyle(Color(0x7F1D1D))
                }
                VStack {
                    Stepper("Tubs for this week: \(fridgeTubs)", value: $fridgeTubs, in: 0...30)
                    Divider()
                    Stepper("Tubs for the freezer: \(freezerTubs)", value: $freezerTubs, in: 0...30)
                }
                .card()
                Button("Save batch", action: save).buttonStyle(PrimaryButton())
                    .disabled(fridgeTubs + freezerTubs == 0)
            }
            .page("Batch done")
            .toolbar { Button("Cancel") { dismiss() } }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.footnote.weight(.semibold)).foregroundStyle(Color.muted)
    }

    private func chips<T: Hashable>(_ options: [T], _ label: @escaping (T) -> String, _ selection: Binding<T>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options, id: \.self) { option in
                    Chip(label: label(option), selected: selection.wrappedValue == option) { selection.wrappedValue = option }
                }
            }
            .padding(1)
        }
    }

    private func save() {
        let time: Date = switch ended {
        case .now: .now
        case .one: .now.addingTimeInterval(-3600)
        case .three: .now.addingTimeInterval(-3 * 3600)
        case .custom: customTime
        }
        store.update("Saved.") {
            $0.saveBatch(name: name, cookingEnded: time, cooling: cooling, leftOutHours: leftOut,
                         approximate: ended != .now, fridgeTubs: fridgeTubs, freezerTubs: freezerTubs)
        }
        dismiss()
    }
}
