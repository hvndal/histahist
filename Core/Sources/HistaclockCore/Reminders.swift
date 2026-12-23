import Foundation

/// What the person chose. Times are minutes after midnight.
public struct ReminderSettings: Codable, Equatable, Sendable {
    public var eatFirst: Bool
    public var eatFirstMinutes: Int
    public var checkIn: Bool
    public var checkInMinutes: Int

    public init(eatFirst: Bool = false, eatFirstMinutes: Int = 17 * 60,
                checkIn: Bool = false, checkInMinutes: Int = 20 * 60) {
        self.eatFirst = eatFirst
        self.eatFirstMinutes = eatFirstMinutes
        self.checkIn = checkIn
        self.checkInMinutes = checkInMinutes
    }
}

public struct PlannedReminder: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// Eat this dish next.
        case eatFirst(dishID: UUID, name: String)
        /// Something in the fridge is marked freeze or toss, and nothing else is waiting.
        case reviewFridge
        /// The evening question. It deliberately carries no food.
        case checkIn
    }

    public let date: Date
    public let kind: Kind
}

public enum ReminderPlanner {
    /// iOS keeps at most 64 pending notifications; two a day for 14 days stays well under.
    public static let days = 14

    public static func plan(_ journal: Journal, settings: ReminderSettings, now: Date,
                            calendar: Calendar = .current) -> [PlannedReminder] {
        var planned: [PlannedReminder] = []
        let today = calendar.startOfDay(for: now)
        for offset in 0..<days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { continue }
            func time(_ minutes: Int) -> Date? {
                calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
            }
            if settings.eatFirst, let date = time(settings.eatFirstMinutes), date > now {
                if let dish = journal.eatFirst(at: date) {
                    planned.append(PlannedReminder(date: date, kind: .eatFirst(dishID: dish.id, name: dish.name)))
                } else if journal.openDishes(at: date).contains(where: { $0.storage == .fridge }) {
                    planned.append(PlannedReminder(date: date, kind: .reviewFridge))
                }
            }
            if settings.checkIn, let date = time(settings.checkInMinutes), date > now,
               !journal.checkIns.contains(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
                planned.append(PlannedReminder(date: date, kind: .checkIn))
            }
        }
        return planned.sorted { $0.date < $1.date }
    }
}
