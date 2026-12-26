import HistaclockCore
import SwiftUI

/// Logs a new batch, or corrects the name and times of one already saved.
struct BatchView: View {
    private enum Ended: CaseIterable {
        case now, one, three, custom

        var label: String {
            switch self {
            case .now: String(localized: "Just now")
            case .one: String(localized: "1 h ago")
            case .three: String(localized: "3 h ago")
            case .custom: String(localized: "Set a time")
            }
        }
    }

    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    private let editing: Dish?
    private let onSaved: () -> Void
    @State private var name: String
    @State private var ended: Ended
    @State private var customTime: Date
    @State private var cooling: Cooling
    @State private var leftOut: Double
    @State private var approximate: Bool
    @State private var fridgeTubs = 2
    @State private var freezerTubs = 0

    init(editing: Dish? = nil, onSaved: @escaping () -> Void = {}) {
        self.editing = editing
        self.onSaved = onSaved
        _name = State(initialValue: editing?.name ?? "")
        _ended = State(initialValue: editing == nil ? .now : .custom)
        _customTime = State(initialValue: editing?.cookingEnded ?? .now)
        _cooling = State(initialValue: editing?.cooling ?? .shallowTubs)
        _leftOut = State(initialValue: editing?.leftOutHours ?? 0)
        _approximate = State(initialValue: editing?.approximate ?? false)
    }

    var body: some View {
        NavigationStack {
            Group {
                LiquidOrb(level: 0.12, color: Color(0x1FA58E), emoji: foodEmoji(name), size: 120)
                    .frame(maxWidth: .infinity)
                TextField(String(localized: "Dish name"), text: $name)
                    .padding(14).surface(radius: Radius.control)
                if editing == nil && !recent.isEmpty {
                    FlowLayout {
                        ForEach(recent, id: \.self) { dish in
                            Chip(label: dish, selected: name == dish) { name = dish }
                        }
                    }
                }
                Text(String(localized: "Cooking ended")).sectionHeading()
                if editing == nil {
                    chips(Ended.allCases, \.label, $ended)
                }
                if ended == .custom {
                    DatePicker(String(localized: "Ended at"), selection: $customTime, in: ...Date.now).card()
                }
                if editing != nil {
                    Toggle(String(localized: "The time is approximate"), isOn: $approximate).card()
                }
                Text(String(localized: "How it cooled")).sectionHeading()
                chips(Cooling.allCases, \.label, $cooling)
                Text(String(localized: "Left out before the fridge")).sectionHeading()
                chips(leftOutChoices, leftOutLabel, $leftOut)
                if leftOut > HistaClock.maxCounterHours {
                    Label(String(localized: "Food-safety guidance says to toss cooked food left out more than 2 hours."),
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Color.warning)
                }
                if editing == nil {
                    VStack {
                        Stepper(String(localized: "Tubs for this week: \(fridgeTubs)"), value: $fridgeTubs, in: 0...30)
                        Divider()
                        Stepper(String(localized: "Tubs for the freezer: \(freezerTubs)"), value: $freezerTubs, in: 0...30)
                    }
                    .card()
                }
            }
            .page(editing == nil ? String(localized: "Batch done") : String(localized: "Edit dish"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Cancel")) { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(editing == nil ? String(localized: "Save batch") : String(localized: "Save changes"), action: save)
                    .buttonStyle(PrimaryButton())
                    .disabled(editing == nil && fridgeTubs + freezerTubs == 0)
                    .padding(.horizontal, Space.page).padding(.vertical, Space.small)
                    .background(Color.page)
            }
            .onAppear(perform: fillFromLastTime)
        }
        .fontDesign(.rounded)
    }

    /// The last few dish names, newest first, so a repeat batch is one tap.
    private var recent: [String] {
        var seen = Set<String>()
        return store.journal.dishes.sorted { $0.cookingEnded > $1.cookingEnded }
            .map(\.name).filter { seen.insert($0).inserted }.prefix(3).map { $0 }
    }

    private func fillFromLastTime() {
        guard editing == nil, let last = store.journal.dishes.max(by: { $0.cookingEnded < $1.cookingEnded }) else { return }
        cooling = last.cooling
    }

    private var leftOutChoices: [Double] {
        let usual = [0.0, 1, 2, 3]
        if let hours = editing?.leftOutHours, !usual.contains(hours) { return (usual + [hours]).sorted() }
        return usual
    }

    private func leftOutLabel(_ hours: Double) -> String {
        if hours == 0 { return String(localized: "None") }
        if hours > HistaClock.maxCounterHours { return String(localized: "Over 2 h") }
        return String(localized: "About \(hoursText(hours))")
    }

    private func chips<T: Hashable>(_ options: [T], _ label: @escaping (T) -> String, _ selection: Binding<T>) -> some View {
        FlowLayout {
            ForEach(options, id: \.self) { option in
                Chip(label: label(option), selected: selection.wrappedValue == option) { selection.wrappedValue = option }
            }
        }
    }

    private func save() {
        let time: Date = switch ended {
        case .now: .now
        case .one: .now.addingTimeInterval(-3600)
        case .three: .now.addingTimeInterval(-3 * 3600)
        case .custom: customTime
        }
        let saved: Bool
        if let editing {
            saved = store.update(String(localized: "Saved.")) {
                $0.editDish(editing.id, name: name, cookingEnded: time, cooling: cooling,
                            leftOutHours: leftOut, approximate: approximate)
            }
        } else {
            saved = store.update(String(localized: "Saved.")) {
                $0.saveBatch(name: name, cookingEnded: time, cooling: cooling, leftOutHours: leftOut,
                             approximate: ended != .now, fridgeTubs: fridgeTubs, freezerTubs: freezerTubs)
            }
        }
        dismiss()
        if saved { onSaved() }
    }
}
