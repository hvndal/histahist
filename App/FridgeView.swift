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
                if store.loadFailed {
                    Text(String(localized: "Your saved file couldn't be read, so nothing is being changed. Restore from an export."))
                        .foregroundStyle(Color.warning).card()
                }
                if dishes.isEmpty {
                    VStack(spacing: Space.large) {
                        BrandMark()
                        Text(String(localized: "Your fridge is clear. Tap Batch done after you cook."))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                }
                let first = store.journal.eatFirst(at: context.date)
                if let first {
                    Text(String(localized: "What to eat first")).sectionHeading()
                    let reading = HistaClock.read(first, at: context.date)
                    VStack(spacing: Space.large) {
                        DishRow(dish: first, reading: reading, ringSize: 72)
                        DishActions(dish: first, reading: reading)
                    }
                    .card()
                }
                let rest = dishes.filter { $0.id != first?.id }
                if !rest.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(rest) { dish in
                            DishRow(dish: dish, reading: HistaClock.read(dish, at: context.date))
                                .padding(.horizontal, 20).padding(.vertical, 14)
                                .contextMenu {
                                    DishButtons(dish: dish, reading: HistaClock.read(dish, at: context.date))
                                }
                            if dish.id != rest.last?.id { Divider().padding(.leading, 20) }
                        }
                    }
                    .surface()
                }
                Text(String(localized: "\(AppInfo.name) estimates how much a dish has aged. It doesn't measure histamine."))
                    .font(.footnote).foregroundStyle(Color.muted)
            }
            .page(String(localized: "Fridge"))
        }
        .safeAreaInset(edge: .bottom) {
            Button(String(localized: "Batch done")) { addingBatch = true }
                .buttonStyle(PrimaryButton())
                .padding(.horizontal, Space.page).padding(.vertical, Space.small)
                .background(Color.page)
        }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                NavigationLink { HistoryView() } label: {
                    Label(String(localized: "History"), systemImage: "clock.arrow.circlepath")
                }
                NavigationLink { SettingsView() } label: {
                    Label(String(localized: "Settings"), systemImage: "gearshape")
                }
            }
        }
        .sheet(isPresented: $addingBatch) { BatchView() }
    }
}

private struct DishRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let dish: Dish
    let reading: ClockReading
    var ringSize: CGFloat = 48

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.medium))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Space.large))
        NavigationLink { DishView(id: dish.id) } label: {
            layout {
                FreshnessRing(reading: reading, size: ringSize)
                VStack(alignment: .leading, spacing: 3) {
                    Text(dish.title).font(.headline)
                    Badge(reading: reading)
                    Text(reading.usedText).font(.subheadline).foregroundStyle(Color.muted)
                    if let warning = reading.safetyText {
                        Text(warning).font(.footnote.weight(.semibold)).foregroundStyle(Color.warning)
                    }
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold))
                    .foregroundStyle(Color.muted).accessibilityHidden(true)
            }
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
    }
}

struct DishActions: View {
    let dish: Dish
    let reading: ClockReading

    var body: some View {
        // Stack the buttons when large text or a long translation won't fit on one row.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.small) {
                DishButtons(dish: dish, reading: reading).lineLimit(2).multilineTextAlignment(.center)
            }
            VStack(spacing: Space.small) { DishButtons(dish: dish, reading: reading) }
        }
        .buttonStyle(SecondaryButton())
    }
}

/// The ways to finish or move a dish, used as buttons and in the long-press menu.
struct DishButtons: View {
    @Environment(Store.self) private var store
    let dish: Dish
    let reading: ClockReading

    var body: some View {
        if dish.storage == .freezer && !reading.pastSafetyLimit {
            Button(String(localized: "Move to fridge")) {
                store.update(String(localized: "Back in the fridge. Clock running.")) {
                    $0.move(dish.id, to: .fridge, at: .now)
                }
            }
        } else {
            Button(reading.band == .toss ? String(localized: "Ate anyway") : String(localized: "Ate")) {
                store.finish(dish.id, tossed: false)
            }
            if !reading.pastSafetyLimit {
                Button(String(localized: "Froze")) {
                    store.update(String(localized: "Moved to the freezer. Clock paused.")) {
                        $0.move(dish.id, to: .freezer, at: .now)
                    }
                }
            }
        }
        Button(String(localized: "Tossed")) { store.finish(dish.id, tossed: true) }
    }
}

struct DishView: View {
    @Environment(Store.self) private var store
    let id: UUID
    @State private var editing: Dish?

    var body: some View {
        let current = store.journal.dishes.first { $0.id == id && $0.outcome == nil }
        TimelineView(.periodic(from: .now, by: 60)) { context in
            Group {
                if let dish = current {
                    let reading = HistaClock.read(dish, at: context.date)
                    VStack(alignment: .leading, spacing: Space.medium) {
                        FreshnessRing(reading: reading, size: 140)
                            .frame(maxWidth: .infinity)
                        Badge(reading: reading)
                        Text(reading.usedText).font(.headline)
                        Text(String(localized: "Counter \(hoursText(reading.counterHours)) · Fridge \(hoursText(reading.fridgeHours)) · Freezer \(hoursText(reading.freezerHours))"))
                            .font(.footnote).foregroundStyle(Color.muted)
                        if let warning = reading.safetyText {
                            Label(warning, systemImage: "exclamationmark.triangle.fill")
                                .font(.footnote.weight(.semibold)).foregroundStyle(Color.warning)
                        }
                        if dish.approximate {
                            Text(String(localized: "Start time is approximate, so the range is wider."))
                                .font(.footnote).foregroundStyle(Color.muted)
                        }
                        NavigationLink(String(localized: "How this is counted")) { HowView() }
                            .font(.subheadline.weight(.bold))
                            .frame(minHeight: 44)
                    }
                    .card()
                    DishActions(dish: dish, reading: reading)
                } else {
                    Text(String(localized: "All done with this one.")).card()
                }
            }
            .page(current?.title ?? String(localized: "Dish"))
        }
        .toolbar {
            if let dish = current {
                Button(String(localized: "Edit")) { editing = dish }
            }
        }
        .sheet(item: $editing) { BatchView(editing: $0) }
    }
}

struct HowView: View {
    private let rules: [(title: String, detail: String)] = [
        (String(localized: "Fridge"), String(localized: "1 hour counts as 1 fridge-hour. We assume a fridge at about 6 °C (43 °F).")),
        (String(localized: "Counter"), String(localized: "1 hour at room temperature counts as about 8 fridge-hours.")),
        (String(localized: "Freezer"), String(localized: "The clock pauses.")),
        (String(localized: "Cooling"), String(localized: "A big pot cooled whole adds hours. Shallow tubs add none.")),
        (String(localized: "Why a range"), String(localized: "Fridges and dishes differ, so we show a likely span, not an exact number.")),
        (String(localized: "Food-safety limits"), String(localized: "A dish turns red after 4 days in the fridge, or more than 2 hours left out, whatever the clock says.")),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(rules, id: \.title) { rule in
                VStack(alignment: .leading, spacing: 2) {
                    Text(rule.title).font(.headline)
                    Text(rule.detail)
                }
                .accessibilityElement(children: .combine)
            }
            Text(String(localized: "These weights are rough estimates.")).font(.footnote).foregroundStyle(Color.muted)
        }
        .card()
        .page(String(localized: "How this is counted"))
    }
}
