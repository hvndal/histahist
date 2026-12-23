import Foundation

public enum Transfer {
    public static func json(_ journal: Journal) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(journal)
    }

    public static func journal(from data: Data) throws -> Journal {
        try JSONDecoder().decode(Journal.self, from: data)
    }

    public static func csv(_ journal: Journal) -> String {
        let iso = ISO8601DateFormatter()
        var rows = [["type", "date", "name_or_mood", "detail"]]
        for dish in journal.dishes {
            rows.append(["dish", iso.string(from: dish.cookingEnded), dish.tubs > 1 ? "\(dish.name) × \(dish.tubs)" : dish.name,
                         dish.outcome?.rawValue ?? dish.storage.rawValue])
        }
        for checkIn in journal.checkIns {
            rows.append(["checkin", iso.string(from: checkIn.date), checkIn.mood.rawValue,
                         checkIn.factors.joined(separator: "; ")])
        }
        for food in journal.foods {
            rows.append(["food", food.backSince.map(iso.string(from:)) ?? "", food.name,
                         food.backSince == nil ? "trying" : "back"])
        }
        return rows.map { $0.map(field).joined(separator: ",") }.joined(separator: "\n") + "\n"
    }

    /// Quotes a CSV field and stops spreadsheets from running it as a formula.
    static func field(_ value: String) -> String {
        let safe = value.first.map { "=+-@".contains($0) } == true ? "'" + value : value
        return "\"" + safe.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
