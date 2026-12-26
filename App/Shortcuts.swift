import AppIntents
import HistaclockCore

struct BatchDoneIntent: AppIntent {
    static let title: LocalizedStringResource = "Batch done"
    static let description = IntentDescription("Log a batch that just finished cooking.")

    @Parameter(title: "Dish") var dish: String
    @Parameter(title: "Fridge tubs", default: 2, inclusiveRange: (0, 30)) var fridgeTubs: Int
    @Parameter(title: "Freezer tubs", default: 0, inclusiveRange: (0, 30)) var freezerTubs: Int

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        guard !store.loadFailed else {
            return .result(dialog: IntentDialog(LocalizedStringResource("I couldn't read your saved data. Open \(AppInfo.name).")))
        }
        guard fridgeTubs + freezerTubs > 0 else {
            return .result(dialog: IntentDialog(LocalizedStringResource("No tubs, so nothing was saved.")))
        }
        let saved = store.update {
            $0.saveBatch(name: dish, cookingEnded: .now, cooling: .shallowTubs, leftOutHours: 0,
                         approximate: false, fridgeTubs: fridgeTubs, freezerTubs: freezerTubs)
        }
        guard saved else {
            return .result(dialog: IntentDialog(LocalizedStringResource("Couldn't save. Check that the phone has free space.")))
        }
        // Finish planning reminders before iOS suspends the app.
        await Reminders.reschedule(store.journal).value
        return .result(dialog: IntentDialog(LocalizedStringResource("Saved \(dish). Fridge tubs: \(fridgeTubs). Freezer tubs: \(freezerTubs).")))
    }
}

struct EatFirstIntent: AppIntent {
    static let title: LocalizedStringResource = "What should I eat first?"

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let now = Date.now
        let journal = Store.shared.journal
        guard let next = journal.eatFirst(at: now) else {
            if journal.openDishes(at: now).contains(where: { $0.storage == .fridge }) {
                return .result(dialog: IntentDialog(LocalizedStringResource("Your fridge tubs are marked freeze or toss. Open \(AppInfo.name) to check them.")))
            }
            return .result(dialog: IntentDialog(LocalizedStringResource("Nothing in the fridge is waiting.")))
        }
        let used = HistaClock.read(next, at: now).usedText
        return .result(dialog: IntentDialog(LocalizedStringResource("\(next.displayName). \(used).")))
    }
}

/// A tub in the fridge that Siri can name.
struct DishEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("Dish"))
    static let defaultQuery = DishQuery()

    let id: UUID
    let name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct DishQuery: EntityStringQuery {
    @MainActor private var waiting: [DishEntity] {
        Store.shared.journal.openDishes(at: .now).filter { $0.storage == .fridge }
            .map { DishEntity(id: $0.id, name: $0.displayName) }
    }

    @MainActor func entities(for identifiers: [UUID]) async throws -> [DishEntity] {
        waiting.filter { identifiers.contains($0.id) }
    }

    @MainActor func entities(matching string: String) async throws -> [DishEntity] {
        waiting.filter { $0.name.localizedStandardContains(string) }
    }

    @MainActor func suggestedEntities() async throws -> [DishEntity] { waiting }
}

struct AteDishIntent: AppIntent {
    static let title: LocalizedStringResource = "Ate a dish"

    @Parameter(title: "Dish") var dish: DishEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        guard let found = store.journal.dishes.first(where: { $0.id == dish.id && $0.outcome == nil }) else {
            return .result(dialog: IntentDialog(LocalizedStringResource("I couldn't find that dish.")))
        }
        let unsafe = HistaClock.read(found, at: .now).pastSafetyLimit
        guard store.update(nil, { $0.finishTub(found.id, tossed: false, at: .now) }) else {
            return .result(dialog: IntentDialog(LocalizedStringResource("Couldn't save. Check that the phone has free space.")))
        }
        await Reminders.reschedule(store.journal).value
        if unsafe {
            return .result(dialog: IntentDialog(LocalizedStringResource("Logged. \(dish.name) was past a food-safety limit, so throw the rest away.")))
        }
        return .result(dialog: IntentDialog(LocalizedStringResource("Logged \(dish.name) as eaten.")))
    }
}

struct FreezeDishIntent: AppIntent {
    static let title: LocalizedStringResource = "Freeze a dish"

    @Parameter(title: "Dish") var dish: DishEntity

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let store = Store.shared
        var moved = false
        let saved = store.update(nil) { moved = $0.move(dish.id, to: .freezer, at: .now) }
        guard saved, moved else {
            return .result(dialog: IntentDialog(LocalizedStringResource("\(dish.name) can't be frozen. Open \(AppInfo.name) to check it.")))
        }
        await Reminders.reschedule(store.journal).value
        return .result(dialog: IntentDialog(LocalizedStringResource("\(dish.name) is in the freezer. Clock paused.")))
    }
}

enum MoodChoice: String, AppEnum {
    case fine, off, flare

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("Feeling"))
    static let caseDisplayRepresentations: [MoodChoice: DisplayRepresentation] = [
        .fine: DisplayRepresentation(title: LocalizedStringResource("Fine")),
        .off: DisplayRepresentation(title: LocalizedStringResource("A bit off")),
        .flare: DisplayRepresentation(title: LocalizedStringResource("Flare")),
    ]
}

struct CheckInIntent: AppIntent {
    static let title: LocalizedStringResource = "Log how I feel"

    @Parameter(title: "Feeling") var feeling: MoodChoice

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let mood = Mood(rawValue: feeling.rawValue) ?? .off
        let store = Store.shared
        guard store.update(nil, haptic: false, { $0.checkIns.append(CheckIn(date: .now, mood: mood)) }) else {
            return .result(dialog: IntentDialog(LocalizedStringResource("Couldn't save. Check that the phone has free space.")))
        }
        await Reminders.reschedule(store.journal).value
        if mood == .flare {
            return .result(dialog: IntentDialog(LocalizedStringResource("Flare logged.")))
        }
        return .result(dialog: IntentDialog(LocalizedStringResource("Check-in saved.")))
    }
}

struct HistaclockShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: BatchDoneIntent(), phrases: ["\(.applicationName) batch done"],
                    shortTitle: "Batch done", systemImageName: "takeoutbag.and.cup.and.straw")
        AppShortcut(intent: EatFirstIntent(), phrases: ["What should I eat first in \(.applicationName)"],
                    shortTitle: "Eat first", systemImageName: "fork.knife")
        AppShortcut(intent: AteDishIntent(), phrases: ["\(.applicationName) ate \(\.$dish)", "\(.applicationName) I ate something"],
                    shortTitle: "Ate a dish", systemImageName: "checkmark.circle")
        AppShortcut(intent: FreezeDishIntent(), phrases: ["\(.applicationName) freeze \(\.$dish)", "\(.applicationName) freeze something"],
                    shortTitle: "Freeze a dish", systemImageName: "snowflake")
        AppShortcut(intent: CheckInIntent(), phrases: ["\(.applicationName) check in", "Log how I feel in \(.applicationName)"],
                    shortTitle: "Check in", systemImageName: "heart.text.square")
    }
}
