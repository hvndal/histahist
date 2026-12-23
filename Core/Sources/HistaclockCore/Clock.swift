import Foundation

public enum Band: String, CaseIterable, Sendable {
    case fresh, soon, toss, frozen
}

/// Which food-safety limit was crossed.
public enum SafetyLimit: Equatable, Sendable { case leftOut, tooLongInFridge }

/// The mascot's expression. It is never cheerful on a flare day.
public enum MascotFace: Equatable, Sendable {
    case happy, meh, worried, asleep, quiet

    public init(band: Band, flareDay: Bool) {
        switch band {
        case .toss: self = .worried
        case .frozen: self = .asleep
        case .fresh: self = flareDay ? .quiet : .happy
        case .soon: self = flareDay ? .quiet : .meh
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
    /// Set when a food-safety limit was crossed, whatever the estimate says.
    public let safetyLimit: SafetyLimit?

    public var pastSafetyLimit: Bool { safetyLimit != nil }
    public var lowHours: Int { Int(low.rounded()) }
    public var highHours: Int { Int(high.rounded()) }

    /// How full the mascot tub is, from 0 to 1.
    public var fillLevel: Double {
        if pastSafetyLimit { return 1 }
        return min(1, max(0, (band == .frozen ? low : high) / HistaClock.budget))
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
        let limit: SafetyLimit? = counter > maxCounterHours ? .leftOut
            : fridge >= maxFridgeHours ? .tooLongInFridge : nil

        let band: Band
        if limit != nil { band = .toss }
        else if dish.storage == .freezer { band = .frozen }
        else if high >= budget { band = .toss }
        else if high >= budget / 2 { band = .soon }
        else { band = .fresh }

        return ClockReading(counterHours: counter, fridgeHours: fridge, freezerHours: freezer,
                            low: low, high: high, band: band, safetyLimit: limit)
    }
}
