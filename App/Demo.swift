#if DEBUG
import Foundation
import HistaclockCore

/// Sample data for screenshots, chosen with the launch argument `-demoScreen <name>`.
enum Demo {
    static var screen: String? { UserDefaults.standard.string(forKey: "demoScreen") }

    static func journal(now: Date = .now) -> Journal {
        func ago(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }
        var journal = Journal()
        journal.dishes = [
            Dish(name: "Chicken and rice soup", cookingEnded: ago(27), tubs: 2),
            Dish(name: "Roast chicken", cookingEnded: ago(44), approximate: true),
            Dish(name: "Veg pasta", cookingEnded: ago(5)),
            Dish(name: "Lentil dal", cookingEnded: ago(50), tubs: 3, storage: .freezer),
        ]
        // Twelve earlier days, so the hunch has something to show.
        for day in 1...12 {
            let off = day <= 6
            let eaten = ago(Double(day) * 48)
            var meal = Dish(name: "Chili", cookingEnded: eaten.addingTimeInterval(off ? -30 * 3600 : -3 * 3600))
            meal.outcome = .ate
            meal.closedAt = eaten
            journal.dishes.append(meal)
            journal.checkIns.append(CheckIn(date: eaten.addingTimeInterval(1800), mood: off ? .off : .fine))
        }
        journal.foods = [
            Food(name: "Spinach", backSince: now), Food(name: "Tomato", backSince: now),
            Food(name: "Avocado", backSince: now), Food(name: "Strawberries"),
        ]
        return journal
    }
}
#endif
