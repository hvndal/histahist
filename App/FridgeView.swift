import HistaclockCore
import SwiftUI

struct FridgeView: View {
    @Environment(Store.self) private var store
    @State private var addingBatch = false

    var body: some View {
        // Redraw every minute so the clocks keep moving.
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let dishes = store.journal.openDishes(at: context.date)
            Group {
                Button("Batch done") { addingBatch = true }.buttonStyle(PrimaryButton())
                if dishes.isEmpty {
                    Text("Your fridge is clear. Tap Batch done after you cook.").foregroundStyle(Color.muted).card()
                }
                ForEach(dishes) { dish in
                    let reading = HistaClock.read(dish, at: context.date)
                    VStack(alignment: .leading, spacing: 10) {
                        NavigationLink { DishView(id: dish.id) } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(dish.title).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
                                    Badge(text: reading.band.label, background: reading.band.colors.background,
                                          foreground: reading.band.colors.text)
                                }
                                Text(reading.usedText).font(.subheadline).foregroundStyle(Color.muted)
                                Text("\(dish.storage == .fridge ? "Fridge" : "Freezer") · cooked \(dish.cookingEnded.formatted(.dateTime.weekday().hour().minute()))")
                                    .font(.caption).foregroundStyle(Color.muted)
                            }
                        }
                        .buttonStyle(.plain)
                        DishActions(dish: dish, reading: reading)
                    }
                    .card()
                }
                Text("Histaclock estimates how much a dish has aged. It doesn't measure histamine.")
                    .font(.caption).foregroundStyle(Color.muted)
            }
            .page("Fridge")
        }
        .toolbar {
            NavigationLink { DataView() } label: { Label("Your data", systemImage: "square.and.arrow.down") }
        }
        .sheet(isPresented: $addingBatch) { BatchView() }
    }
}

struct DishActions: View {
    @Environment(Store.self) private var store
    let dish: Dish
    let reading: ClockReading

    var body: some View {
        HStack(spacing: 8) {
            if dish.storage == .freezer && !reading.pastSafetyLimit {
                Button("Move to fridge") {
                    store.update("Back in the fridge. Clock running.") { $0.move(dish.id, to: .fridge, at: .now) }
                }
            } else {
                Button(reading.band == .toss ? "Ate anyway" : "Ate") {
                    store.update("Logged as eaten.") { $0.finishTub(dish.id, tossed: false, at: .now) }
                }
                if !reading.pastSafetyLimit {
                    Button("Froze") {
                        store.update("Moved to the freezer. Clock paused.") { $0.move(dish.id, to: .freezer, at: .now) }
                    }
                }
            }
            Button("Tossed") {
                store.update("Logged as tossed.") { $0.finishTub(dish.id, tossed: true, at: .now) }
            }
        }
        .buttonStyle(SecondaryButton())
    }
}

struct DishView: View {
    @Environment(Store.self) private var store
    let id: UUID

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Group {
                if let dish = store.journal.dishes.first(where: { $0.id == id && $0.outcome == nil }) {
                    let reading = HistaClock.read(dish, at: context.date)
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(dish.title).font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
                            Badge(text: reading.band.label, background: reading.band.colors.background,
                                  foreground: reading.band.colors.text)
                        }
                        Text(reading.usedText)
                        Text("Counter \(hours(reading.counterHours)) · Fridge \(hours(reading.fridgeHours)) · Freezer \(hours(reading.freezerHours))")
                            .font(.footnote).foregroundStyle(Color.muted)
                        if let warning = reading.safetyText {
                            Text(warning).font(.footnote).foregroundStyle(reading.band.colors.text)
                        }
                        if dish.approximate {
                            Text("Start time is approximate, so the range is wider.")
                                .font(.footnote).foregroundStyle(Color(0x78350F))
                        }
                        NavigationLink("How this is counted") { HowView() }.font(.subheadline.weight(.semibold))
                    }
                    .card()
                    DishActions(dish: dish, reading: reading)
                } else {
                    Text("All done with this one.").card()
                }
            }
            .page("Dish")
        }
    }

    private func hours(_ value: Double) -> String { "\(Int(value.rounded())) h" }
}

struct HowView: View {
    private let rules: [(String, String)] = [
        ("Fridge", "1 hour counts as 1 fridge-hour. We assume a 6 °C fridge."),
        ("Counter", "1 hour at room temperature counts as about 8 fridge-hours."),
        ("Freezer", "The clock pauses."),
        ("Cooling", "A big pot cooled whole adds hours. Shallow tubs add none."),
        ("Why a range", "Fridges and dishes differ, so we show a likely span, not an exact number."),
        ("Food-safety limits", "A dish turns red after 4 days in the fridge, or more than 2 hours left out, whatever the clock says."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(rules, id: \.0) { rule in
                Text("\(Text(rule.0 + ":").bold()) \(rule.1)")
            }
            Text("These weights are rough estimates.").font(.footnote).foregroundStyle(Color.muted)
        }
        .card()
        .page("How this is counted")
    }
}
