import Foundation

public enum Band: String, Sendable {
    case fresh, soon, toss, frozen
    public var label: String {
        switch self {
        case .fresh: "Fresh"
        case .soon: "Use soon"
        case .toss: "Freeze or toss"
        case .frozen: "Frozen"
        }
    }
}

public struct ClockReading: Equatable, Sendable {
    public let counterHours: Double
    public let fridgeHours: Double
    public let freezerHours: Double
    /// Likely span of fridge-hours used.
    public let low: Double
    public let high: Double
    public let band: Band
    /// A food-safety limit was crossed, whatever the estimate says.
    public let pastSafetyLimit: Bool

    public var usedText: String {
        if band == .frozen { return "Clock paused at about \(Int(low.rounded())) fridge-hours" }
        return "About \(Int(low.rounded()))–\(Int(high.rounded())) of \(Int(HistaClock.budget)) fridge-hours used"
    }

    public var safetyText: String? {
        guard pastSafetyLimit else { return nil }
        return counterHours > HistaClock.maxCounterHours
            ? "Left out more than 2 hours. Food-safety guidance says toss it."
            : "More than 4 days in the fridge. Food-safety guidance says toss it."
    }
}

/// An estimate of how much a dish has aged. It does not measure histamine.
public enum HistaClock {
    public static let budget = 48.0
    public static let counterWeight = 8.0
    public static let maxFridgeHours = 96.0
    public static let maxCounterHours = 2.0

    /// Extra fridge-hours for slow cooling. These are placeholder weights with no cited source yet.
    public static func coolingPenalty(_ cooling: Cooling) -> Double {
        cooling == .inThePot ? 4 : 0
    }

    public static func read(_ dish: Dish, at now: Date) -> ClockReading {
        let end = dish.closedAt.map { min($0, now) } ?? now
        var fridge = 0.0, freezer = 0.0
        for (index, segment) in dish.segments.enumerated() {
            let next = index + 1 < dish.segments.count ? dish.segments[index + 1].start : end
            let hours = max(0, next.timeIntervalSince(segment.start) / 3600)
            switch segment.storage {
            case .fridge: fridge += hours
            case .freezer: freezer += hours
            }
        }
        let counter = dish.leftOutHours
        let used = counter * counterWeight + fridge + coolingPenalty(dish.cooling)
        let low = dish.approximate ? used * 0.9 : used
        let high = used * (dish.approximate ? 1.35 : 1.25)
        let unsafe = counter > maxCounterHours || fridge >= maxFridgeHours

        let band: Band
        if unsafe { band = .toss }
        else if dish.storage == .freezer { band = .frozen }
        else if high >= budget { band = .toss }
        else if high >= budget / 2 { band = .soon }
        else { band = .fresh }

        return ClockReading(counterHours: counter, fridgeHours: fridge, freezerHours: freezer,
                            low: low, high: high, band: band, pastSafetyLimit: unsafe)
    }
}
