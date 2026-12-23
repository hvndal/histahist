import Foundation

public enum Cooling: String, Codable, CaseIterable, Sendable {
    case shallowTubs, inThePot, iceBath
    public var label: String {
        switch self {
        case .shallowTubs: "Shallow tubs"
        case .inThePot: "In the pot"
        case .iceBath: "Ice bath"
        }
    }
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
    public var title: String { tubs > 1 ? "\(name) × \(tubs)" : name }
}

public enum Mood: String, Codable, CaseIterable, Sendable {
    case fine, off, flare
    public var label: String {
        switch self {
        case .fine: "Fine"
        case .off: "A bit off"
        case .flare: "Flare"
        }
    }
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
