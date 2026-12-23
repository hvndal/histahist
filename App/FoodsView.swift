import HistaclockCore
import SwiftUI

struct FoodsView: View {
    @Environment(Store.self) private var store
    @State private var newFood = ""

    var body: some View {
        let count = store.journal.foodsBack(inMonthOf: .now)
        Group {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "Foods back in \(Date.now.formatted(.dateTime.month(.wide)))")).sectionHeading()
                Text(count.formatted()).font(.largeTitle.bold())
                Text(String(localized: "We count what you add back, not what you cut.")).font(.subheadline)
            }
            .card()
            .accessibilityElement(children: .combine)
            ForEach(store.journal.foods) { food in
                HStack {
                    Text(food.name).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                    Button { toggle(food.id) } label: {
                        Label(food.backSince == nil ? String(localized: "Trying") : String(localized: "Back"),
                              systemImage: food.backSince == nil ? "hourglass" : "checkmark.circle.fill")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .accessibilityLabel(food.backSince == nil
                        ? String(localized: "\(food.name): trying. Mark as back.")
                        : String(localized: "\(food.name): back. Mark as trying."))
                }
                .card()
            }
            HStack {
                TextField(String(localized: "Food to try next"), text: $newFood).onSubmit(add)
                Button(String(localized: "Add"), action: add).frame(minWidth: 44, minHeight: 44)
            }
            .card()
            ShareLink(item: summary) { Text(String(localized: "Make a one-page summary for my doctor")) }
                .buttonStyle(SecondaryButton())
        }
        .page(String(localized: "Foods back"))
    }

    private func add() {
        let name = newFood.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        store.update { $0.foods.append(Food(name: name)) }
        newFood = ""
    }

    private func toggle(_ id: UUID) {
        store.update { journal in
            guard let i = journal.foods.firstIndex(where: { $0.id == id }) else { return }
            journal.foods[i].backSince = journal.foods[i].backSince == nil ? .now : nil
        }
    }

    private var summary: String {
        let foods = store.journal.foods
        let back = foods.filter { $0.backSince != nil }.map(\.name)
        let trying = foods.filter { $0.backSince == nil }.map(\.name)
        let hunch = store.journal.hunch()
        var lines: [String] = [
            String(localized: "\(AppInfo.name) summary. These are self-logged patterns, not a diagnosis."),
            back.isEmpty ? String(localized: "Foods back: none yet")
                : String(localized: "Foods back: \(back.formatted(.list(type: .and)))"),
            trying.isEmpty ? String(localized: "Trying: none")
                : String(localized: "Trying: \(trying.formatted(.list(type: .and)))"),
            String(localized: "Off days logged: \(hunch.offDays). Fine days logged: \(hunch.fineDays)."),
        ]
        if hunch.isWorthShowing {
            lines.append(String(localized: "Older leftovers came first on off days: \(hunch.offAfterOld). On fine days: \(hunch.fineAfterOld)."))
        }
        return lines.joined(separator: "\n")
    }
}
