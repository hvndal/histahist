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

public struct FinishReceipt: Equatable, Sendable {
    public let closedID: UUID
    public let sourceID: UUID
}

/// Everything the app stores. It stays on the phone.
public struct Journal: Codable, Equatable, Sendable {
    public var dishes: [Dish] = []
    public var checkIns: [CheckIn] = []
    public var foods: [Food] = []
    public var customFactors: [String] = []

    public static let maxFactorLength = 30

    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        dishes = try values.decode([Dish].self, forKey: .dishes)
        checkIns = try values.decode([CheckIn].self, forKey: .checkIns)
        foods = try values.decode([Food].self, forKey: .foods)
        // Added after version 0.1.
        customFactors = try values.decodeIfPresent([String].self, forKey: .customFactors) ?? []
    }

    /// The fridge dish to eat next. Dishes marked freeze or toss are never suggested.
    public func eatFirst(at now: Date) -> Dish? {
        openDishes(at: now).first {
            $0.storage == .fridge && HistaClock.read($0, at: now).band != .toss
        }
    }

    /// Tubs eaten this month before the clock ran out.
    public func eatenInTime(inMonthOf date: Date, calendar: Calendar = .current) -> Int {
        dishes.filter { dish in
            dish.outcome == .ate && dish.closedAt.map { calendar.isDate($0, equalTo: date, toGranularity: .month) } == true
        }.count
    }

    /// The worst mood logged on a day, if any.
    public func worstMood(on date: Date, calendar: Calendar = .current) -> Mood? {
        let moods = checkIns.filter { calendar.isDate($0.date, inSameDayAs: date) }.map(\.mood)
        return moods.contains(.flare) ? .flare : moods.contains(.off) ? .off : moods.first
    }

    /// Finished dishes, newest first.
    public var history: [Dish] {
        dishes.filter { $0.outcome != nil }
            .sorted { ($0.closedAt ?? .distantPast) > ($1.closedAt ?? .distantPast) }
    }

    public func isFlareDay(_ date: Date, calendar: Calendar = .current) -> Bool {
        checkIns.contains { $0.mood == .flare && calendar.isDate($0.date, inSameDayAs: date) }
    }

    /// Returns false for an empty name or one already in the list.
    @discardableResult
    public mutating func addCustomFactor(_ name: String) -> Bool {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxFactorLength))
        guard !trimmed.isEmpty,
              !customFactors.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) else { return false }
        customFactors.append(trimmed)
        return true
    }

    /// Stops offering a factor. Past check-ins keep it.
    public mutating func removeCustomFactor(_ name: String) {
        customFactors.removeAll { $0 == name }
    }

    /// Corrects the name and times of an open dish.
    @discardableResult
    public mutating func editDish(_ id: UUID, name: String, cookingEnded: Date, cooling: Cooling,
                                  leftOutHours: Double, approximate: Bool) -> Bool {
        guard let i = dishes.firstIndex(where: { $0.id == id }), dishes[i].outcome == nil,
              !dishes[i].segments.isEmpty else { return false }
        var dish = dishes[i]
        dish.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        dish.cookingEnded = cookingEnded
        dish.cooling = cooling
        dish.leftOutHours = leftOutHours
        dish.approximate = approximate
        dish.segments[0].start = cookingEnded.addingTimeInterval(leftOutHours * 3600)
        // Later moves can't come before the dish was first stored.
        for index in dish.segments.indices.dropFirst() {
            dish.segments[index].start = max(dish.segments[index].start, dish.segments[index - 1].start)
        }
        dishes[i] = dish
        return true
    }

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
            dishes.append(Dish(name: trimmed, cookingEnded: cookingEnded,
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

    /// Takes one tub out of a dish as eaten or tossed. Keep the receipt to undo it.
    @discardableResult
    public mutating func finishTub(_ id: UUID, tossed: Bool, at now: Date) -> FinishReceipt? {
        guard let i = dishes.firstIndex(where: { $0.id == id }), dishes[i].outcome == nil else { return nil }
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
        return FinishReceipt(closedID: done.id, sourceID: id)
    }

    /// Puts a finished tub back, leaving any later changes to other data alone.
    @discardableResult
    public mutating func undoFinish(_ receipt: FinishReceipt) -> Bool {
        guard let closed = dishes.firstIndex(where: { $0.id == receipt.closedID && $0.outcome != nil }) else { return false }
        let tub = dishes[closed]
        if receipt.sourceID != receipt.closedID,
           let source = dishes.firstIndex(where: { $0.id == receipt.sourceID && $0.outcome == nil }),
           dishes[source].segments == tub.segments, dishes[source].name == tub.name,
           dishes[source].cookingEnded == tub.cookingEnded, dishes[source].cooling == tub.cooling,
           dishes[source].leftOutHours == tub.leftOutHours {
            dishes[source].tubs += tub.tubs
            dishes.remove(at: closed)
        } else {
            dishes[closed].outcome = nil
            dishes[closed].closedAt = nil
        }
        return true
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
