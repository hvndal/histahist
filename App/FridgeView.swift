import AppIntents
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
                    HeroCard(dish: first, reading: HistaClock.read(first, at: context.date))
                }
                let rest = dishes.filter { $0.id != first?.id }
                if !rest.isEmpty {
                    Text(String(localized: "Your shelf")).sectionHeading()
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: Space.medium)], spacing: Space.medium) {
                        ForEach(rest) { dish in
                            let reading = HistaClock.read(dish, at: context.date)
                            DishTile(dish: dish, reading: reading)
                                .contextMenu { DishButtons(dish: dish, reading: reading) }
                        }
                    }
                }
                let saved = store.journal.eatenInTime(inMonthOf: context.date)
                if saved > 0 {
                    Label(String(localized: "Eaten in time this month: \(saved)"), systemImage: "sparkles")
                        .font(.headline).symbolEffect(.bounce, value: saved).card()
                }
                SiriTipView(intent: EatFirstIntent())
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

/// The one dish to eat next, as large and alive as it gets.
private struct HeroCard: View {
    let dish: Dish
    let reading: ClockReading

    var body: some View {
        VStack(spacing: Space.large) {
            NavigationLink { DishView(id: dish.id) } label: {
                VStack(spacing: Space.medium) {
                    Text(String(localized: "What to eat first")).font(.subheadline.weight(.heavy))
                    LiquidOrb(level: reading.fillLevel, color: reading.band.ringColor, emoji: foodEmoji(dish.name), size: 170)
                    Text(dish.title).font(.title.weight(.heavy)).multilineTextAlignment(.center)
                    Text(reading.leftText).font(.title3.weight(.bold)).contentTransition(.numericText())
                    Badge(reading: reading)
                    Text(reading.usedText).font(.footnote)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(.plain)
            DishActions(dish: dish, reading: reading)
        }
        .padding(22)
        .background(
            LinearGradient(colors: [Color(0x0E5C54), Color(0x123A5E), Color(0x3B2A6B)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 34, style: .continuous))
        .shadow(color: Color(0x123A5E).opacity(0.35), radius: 24, y: 14)
    }
}

private struct DishTile: View {
    let dish: Dish
    let reading: ClockReading

    var body: some View {
        NavigationLink { DishView(id: dish.id) } label: {
            VStack(spacing: Space.small) {
                LiquidOrb(level: reading.fillLevel, color: reading.band.ringColor, emoji: foodEmoji(dish.name), size: 92)
                Text(dish.title).font(.headline).multilineTextAlignment(.center)
                Badge(reading: reading)
                if reading.band == .fresh || reading.band == .soon {
                    Text(reading.leftText).font(.footnote).foregroundStyle(Color.muted)
                }
                if let warning = reading.safetyText {
                    Text(warning).font(.caption.weight(.semibold)).foregroundStyle(Color.warning)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .surface()
            .shadow(color: .black.opacity(0.07), radius: 12, y: 6)
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.plain)
        .scrollTransition { content, phase in
            content.scaleEffect(phase.isIdentity ? 1 : 0.92).opacity(phase.isIdentity ? 1 : 0.6)
        }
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
                        LiquidOrb(level: reading.fillLevel, color: reading.band.ringColor, emoji: foodEmoji(dish.name), size: 180)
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
                    SiriTipView(intent: AteDishIntent())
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
