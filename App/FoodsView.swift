import HistaclockCore
import SwiftUI

struct FoodsView: View {
    @Environment(Store.self) private var store
    @State private var newFood = ""

    var body: some View {
        let count = store.journal.foodsBack(inMonthOf: .now)
        Group {
            VStack(alignment: .leading, spacing: 4) {
                Text("Foods back this month").font(.footnote.weight(.semibold)).foregroundStyle(Color.muted)
                Text("\(count)").font(.largeTitle.bold())
                Text("We count what you add back, not what you cut.").font(.subheadline)
            }
            .card()
            ForEach(store.journal.foods) { food in
                HStack {
                    Text(food.name).frame(maxWidth: .infinity, alignment: .leading)
                    Button(food.backSince == nil ? "Trying" : "Back") { toggle(food.id) }
                        .buttonStyle(.bordered)
                }
                .card()
            }
            HStack {
                TextField("Food to try next", text: $newFood).onSubmit(add)
                Button("Add", action: add)
            }
            .card()
            ShareLink(item: summary) { Text("Make a one-page summary for my doctor") }
                .buttonStyle(SecondaryButton())
        }
        .page("Foods back")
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
        var lines = ["Histaclock summary. These are self-logged patterns, not a diagnosis.",
                     "Foods back: \(back.isEmpty ? "none yet" : back.joined(separator: ", "))",
                     "Trying: \(trying.isEmpty ? "none" : trying.joined(separator: ", "))",
                     "Off days logged: \(hunch.offDays). Fine days logged: \(hunch.fineDays)."]
        if hunch.isWorthShowing {
            lines.append("Older leftovers came before \(hunch.offAfterOld) off days and \(hunch.fineAfterOld) fine days.")
        }
        return lines.joined(separator: "\n")
    }
}
