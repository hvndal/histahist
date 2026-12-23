import Foundation

public enum Cooling: String, Codable, CaseIterable, Sendable {
    case shallowTubs, inThePot, iceBath
}

public enum Storage: String, Codable, Sendable { case fridge, freezer }

public enum Outcome: String, Codable, Sendable { case ate, ateAnyway, tossed }

/// A stretch of time spent in one place. It lasts until the next segment starts.
public struct Segment: Codable, Equatable, Sendable {
    public var storage: Storage
    public var start: Date
    public init(storage: Storage, start: Date) {
        self.storage = storage
        self.start = start
    }
}

public struct Dish: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var cookingEnded: Date
    public var leftOutHours: Double
    public var cooling: Cooling
    public var approximate: Bool
    public var tubs: Int
    public var segments: [Segment]
    public var outcome: Outcome?
    public var closedAt: Date?

    public init(id: UUID = UUID(), name: String, cookingEnded: Date, leftOutHours: Double = 0,
                cooling: Cooling = .shallowTubs, approximate: Bool = false, tubs: Int = 1,
                storage: Storage = .fridge) {
        self.id = id
        self.name = name
        self.cookingEnded = cookingEnded
        self.leftOutHours = leftOutHours
        self.cooling = cooling
        self.approximate = approximate
        self.tubs = tubs
        // Time left out happens first, then the dish goes into storage.
        self.segments = [Segment(storage: storage, start: cookingEnded.addingTimeInterval(leftOutHours * 3600))]
    }

    public var storage: Storage { segments.last?.storage ?? .fridge }
}

/// The check-in factors that ship with the app. The raw values are saved in the journal, so never change them.
public enum BuiltInFactor: String, CaseIterable, Sendable {
    case poorSleep, stress, period, nightShift, alcohol, fragrance

    /// Version 0.1 saved the English labels instead of ids.
    static let legacy: [String: BuiltInFactor] = [
        "Poor sleep": .poorSleep, "Stress": .stress, "Period": .period,
        "Night shift": .nightShift, "Alcohol": .alcohol, "Fragrance": .fragrance,
    ]
}

/// A check-in factor as saved: a built-in id, or "custom:" followed by the name the person typed.
public enum Factor {
    static let customPrefix = "custom:"
    public static func custom(_ name: String) -> String { customPrefix + name }
    public static func customName(_ id: String) -> String? {
        id.hasPrefix(customPrefix) ? String(id.dropFirst(customPrefix.count)) : nil
    }
}

public enum Mood: String, Codable, CaseIterable, Sendable {
    case fine, off, flare
}

public struct CheckIn: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var date: Date
    public var mood: Mood
    public var factors: [String]
    public init(id: UUID = UUID(), date: Date, mood: Mood, factors: [String] = []) {
        self.id = id
        self.date = date
        self.mood = mood
        self.factors = factors
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        date = try values.decode(Date.self, forKey: .date)
        mood = try values.decode(Mood.self, forKey: .mood)
        factors = try values.decode([String].self, forKey: .factors).map {
            BuiltInFactor.legacy[$0]?.rawValue ?? $0
        }
    }
}

public struct Food: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var name: String
    public var backSince: Date?
    public init(id: UUID = UUID(), name: String, backSince: Date? = nil) {
        self.id = id
        self.name = name
        self.backSince = backSince
    }
}
