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
        guard !store.loadFailed else { return .result(dialog: "I couldn't read your saved data. Open Histaclock.") }
        store.update {
            $0.saveBatch(name: dish, cookingEnded: .now, cooling: .shallowTubs, leftOutHours: 0,
                         approximate: false, fridgeTubs: fridgeTubs, freezerTubs: freezerTubs)
        }
        return .result(dialog: "Saved \(dish). \(fridgeTubs) to the fridge, \(freezerTubs) to the freezer.")
    }
}

struct EatFirstIntent: AppIntent {
    static let title: LocalizedStringResource = "What should I eat first?"

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let now = Date.now
        let next = Store.shared.journal.openDishes(at: now).first {
            $0.storage == .fridge && !HistaClock.read($0, at: now).pastSafetyLimit
        }
        guard let next else { return .result(dialog: "Nothing in the fridge is waiting.") }
        return .result(dialog: "\(next.name). \(HistaClock.read(next, at: now).usedText).")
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
