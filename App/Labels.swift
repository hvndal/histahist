import Foundation
import HistaclockCore

/// Words for the values in Core. Every string here is looked up in Localizable.xcstrings.

enum AppInfo {
    static var name: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? "Histaclock"
    }
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }
}

extension Band {
    var label: String {
        switch self {
        case .fresh: String(localized: "Fresh")
        case .soon: String(localized: "Use soon")
        case .toss: String(localized: "Freeze or toss")
        case .frozen: String(localized: "Frozen")
        }
    }
}

extension Cooling {
    var label: String {
        switch self {
        case .shallowTubs: String(localized: "Shallow tubs")
        case .inThePot: String(localized: "In the pot")
        case .iceBath: String(localized: "Ice bath")
        }
    }
}

extension Storage {
    var label: String {
        switch self {
        case .fridge: String(localized: "Fridge")
        case .freezer: String(localized: "Freezer")
        }
    }
}

extension Outcome {
    var label: String {
        switch self {
        case .ate: String(localized: "Eaten")
        case .ateAnyway: String(localized: "Eaten past the clock")
        case .tossed: String(localized: "Tossed out")
        }
    }
    var symbol: String {
        switch self {
        case .ate: "fork.knife"
        case .ateAnyway: "exclamationmark.triangle"
        case .tossed: "trash"
        }
    }
}

extension Mood {
    var label: String {
        switch self {
        case .fine: String(localized: "Fine")
        case .off: String(localized: "A bit off")
        case .flare: String(localized: "Flare")
        }
    }
    var symbol: String {
        switch self {
        case .fine: "circle"
        case .off: "circle.lefthalf.filled"
        case .flare: "circle.fill"
        }
    }
}

extension BuiltInFactor {
    var label: String {
        switch self {
        case .poorSleep: String(localized: "Poor sleep")
        case .stress: String(localized: "Stress")
        case .period: String(localized: "Period")
        case .nightShift: String(localized: "Night shift")
        case .alcohol: String(localized: "Alcohol")
        case .fragrance: String(localized: "Fragrance")
        }
    }
}

extension Dish {
    var displayName: String { name.isEmpty ? String(localized: "Unnamed dish") : name }
    var title: String { tubs > 1 ? String(localized: "\(displayName) × \(tubs)") : displayName }
}

extension ClockReading {
    var usedText: String {
        if band == .frozen { return String(localized: "Clock paused at about \(lowHours) fridge-hours") }
        return String(localized: "About \(lowHours)–\(highHours) of \(Int(HistaClock.budget)) fridge-hours used")
    }

    var safetyText: String? {
        switch safetyLimit {
        case .leftOut: String(localized: "Left out more than 2 hours. Food-safety guidance says toss it.")
        case .tooLongInFridge: String(localized: "More than 4 days in the fridge. Food-safety guidance says toss it.")
        case nil: nil
        }
    }
}

func hoursText(_ hours: Double) -> String {
    Measurement(value: hours.rounded(), unit: UnitDuration.hours)
        .formatted(.measurement(width: .abbreviated, usage: .asProvided))
}
