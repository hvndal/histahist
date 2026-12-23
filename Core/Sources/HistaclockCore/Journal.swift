import Foundation

public struct Hunch: Equatable, Sendable {
    public let offDays: Int
    public let offAfterOld: Int
    public let fineDays: Int
    public let fineAfterOld: Int
    public let offWithoutClockedFood: Int

    public static let minimumDays = 5
    public static let oldHours = 24.0

    /// Only worth showing with enough days of each kind, and when old food is more common before off days.
    public var isWorthShowing: Bool {
        offDays >= Self.minimumDays && fineDays >= Self.minimumDays && offAfterOld >= 3
            && Double(offAfterOld) / Double(offDays) > Double(fineAfterOld) / Double(fineDays)
    }
}

/// Everything the app stores. It stays on the phone.
public struct Journal: Codable, Equatable, Sendable {
    public var dishes: [Dish] = []
    public var checkIns: [CheckIn] = []
    public var foods: [Food] = []

    public init() {}

    public func openDishes(at now: Date) -> [Dish] {
        dishes.filter { $0.outcome == nil }.sorted {
            let a = HistaClock.read($0, at: now), b = HistaClock.read($1, at: now)
            if ($0.storage == .freezer) != ($1.storage == .freezer) { return $1.storage == .freezer }
            return a.high > b.high
        }
    }

    public mutating func saveBatch(name: String, cookingEnded: Date, cooling: Cooling, leftOutHours: Double,
                                   approximate: Bool, fridgeTubs: Int, freezerTubs: Int) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        for (tubs, storage) in [(fridgeTubs, Storage.fridge), (freezerTubs, Storage.freezer)] where tubs > 0 {
            dishes.append(Dish(name: trimmed.isEmpty ? "New batch" : trimmed, cookingEnded: cookingEnded,
                               leftOutHours: leftOutHours, cooling: cooling, approximate: approximate,
                               tubs: tubs, storage: storage))
        }
    }

    /// Moves a dish between fridge and freezer. Food past a safety limit cannot be moved.
    @discardableResult
    public mutating func move(_ id: UUID, to storage: Storage, at now: Date) -> Bool {
        guard let i = dishes.firstIndex(where: { $0.id == id }), dishes[i].outcome == nil,
              dishes[i].storage != storage, !HistaClock.read(dishes[i], at: now).pastSafetyLimit else { return false }
        // Never start a segment before the previous one (a dish can still be "on the counter").
        let start = max(now, dishes[i].segments.last?.start ?? now)
        dishes[i].segments.append(Segment(storage: storage, start: start))
        return true
    }

    /// Takes one tub out of a dish as eaten or tossed.
    public mutating func finishTub(_ id: UUID, tossed: Bool, at now: Date) {
        guard let i = dishes.firstIndex(where: { $0.id == id }), dishes[i].outcome == nil else { return }
        var done = dishes[i]
        done.tubs = 1
        done.closedAt = now
        done.outcome = tossed ? .tossed : (HistaClock.read(done, at: now).band == .toss ? .ateAnyway : .ate)
        if dishes[i].tubs > 1 {
            done.id = UUID()
            dishes[i].tubs -= 1
            dishes.append(done)
        } else {
            dishes[i] = done
        }
    }

    /// Looks at food eaten on the day of a check-in or the day before. The worst mood of a day wins.
    public func hunch(calendar: Calendar = .current) -> Hunch {
        var days: [Date: Bool] = [:]
        for checkIn in checkIns {
            let day = calendar.startOfDay(for: checkIn.date)
            days[day] = (days[day] ?? false) || checkIn.mood != .fine
        }
        var offDays = 0, offOld = 0, fineDays = 0, fineOld = 0, offNoFood = 0
        for (day, off) in days {
            let from = calendar.date(byAdding: .day, value: -1, to: day)!
            let to = calendar.date(byAdding: .day, value: 1, to: day)!
            // A meal counts only if it came before the day's last check-in.
            let lastCheck = checkIns.filter { $0.date >= day && $0.date < to }.map(\.date).max() ?? to
            let meals = dishes.filter {
                guard let at = $0.closedAt, $0.outcome != .tossed else { return false }
                return at >= from && at <= lastCheck
            }
            let old = meals.contains { HistaClock.read($0, at: now(of: $0)).low >= Hunch.oldHours }
            if off {
                offDays += 1
                if old { offOld += 1 }
                if meals.isEmpty { offNoFood += 1 }
            } else {
                fineDays += 1
                if old { fineOld += 1 }
            }
        }
        return Hunch(offDays: offDays, offAfterOld: offOld, fineDays: fineDays,
                     fineAfterOld: fineOld, offWithoutClockedFood: offNoFood)
    }

    private func now(of dish: Dish) -> Date { dish.closedAt ?? .distantPast }

    public func foodsBack(inMonthOf date: Date, calendar: Calendar = .current) -> Int {
        foods.filter { food in
            food.backSince.map { calendar.isDate($0, equalTo: date, toGranularity: .month) } ?? false
        }.count
    }
}
