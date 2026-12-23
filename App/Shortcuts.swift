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

struct HistaclockShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: BatchDoneIntent(), phrases: ["\(.applicationName) batch done"],
                    shortTitle: "Batch done", systemImageName: "takeoutbag.and.cup.and.straw")
        AppShortcut(intent: EatFirstIntent(), phrases: ["What should I eat first in \(.applicationName)"],
                    shortTitle: "Eat first", systemImageName: "fork.knife")
    }
}
