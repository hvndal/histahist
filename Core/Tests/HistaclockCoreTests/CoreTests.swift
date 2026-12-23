import XCTest
@testable import HistaclockCore

final class CoreTests: XCTestCase {
    let start = Date(timeIntervalSince1970: 1_800_000_000)
    func later(_ hours: Double) -> Date { start.addingTimeInterval(hours * 3600) }
    var utc: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    func testBandsFollowTheUpperEstimate() {
        let dish = Dish(name: "Soup", cookingEnded: start)
        XCTAssertEqual(HistaClock.read(dish, at: later(10)).band, .fresh)
        XCTAssertEqual(HistaClock.read(dish, at: later(30)).band, .soon)
        XCTAssertEqual(HistaClock.read(dish, at: later(40)).band, .toss)
    }

    func testCounterTimeWeighsEightTimesAndTwoHoursIsTheLimit() {
        let oneHour = Dish(name: "Dal", cookingEnded: start, leftOutHours: 1)
        XCTAssertEqual(HistaClock.read(oneHour, at: later(1)).low, 8, accuracy: 0.01)
        let tooLong = Dish(name: "Dal", cookingEnded: start, leftOutHours: 3, storage: .freezer)
        let reading = HistaClock.read(tooLong, at: later(3))
        XCTAssertTrue(reading.pastSafetyLimit)
        XCTAssertEqual(reading.band, .toss)
    }

    func testFreezerPausesTheClockAndFourDaysIsFinal() {
        var journal = Journal()
        journal.saveBatch(name: "Chili", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 2, freezerTubs: 0)
        let id = journal.dishes[0].id
        XCTAssertTrue(journal.move(id, to: .freezer, at: later(10)))
        XCTAssertEqual(HistaClock.read(journal.dishes[0], at: later(500)).fridgeHours, 10, accuracy: 0.01)
        XCTAssertTrue(journal.move(id, to: .fridge, at: later(500)))
        XCTAssertEqual(HistaClock.read(journal.dishes[0], at: later(505)).fridgeHours, 15, accuracy: 0.01)
        XCTAssertFalse(journal.move(id, to: .freezer, at: later(600)))
    }

    func testFinishingOneTubLeavesTheRest() {
        var journal = Journal()
        journal.saveBatch(name: "Chili", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 2, freezerTubs: 4)
        journal.finishTub(journal.dishes[0].id, tossed: false, at: later(50))
        XCTAssertEqual(journal.dishes[0].tubs, 1)
        XCTAssertEqual(journal.dishes.filter { $0.outcome == .ateAnyway }.count, 1)
        XCTAssertEqual(journal.openDishes(at: later(50)).map(\.tubs), [1, 4])
    }

    func testHunchNeedsEnoughDaysAndARealDifference() {
        var journal = Journal()
        XCTAssertFalse(journal.hunch(calendar: utc).isWorthShowing)
        for day in 0..<12 {
            let base = Double(day) * 72
            let off = day < 6
            var dish = Dish(name: "Meal", cookingEnded: later(base - (off ? 30 : 2)))
            dish.outcome = .ate
            dish.closedAt = later(base)
            journal.dishes.append(dish)
            journal.checkIns.append(CheckIn(date: later(base + 1), mood: off ? .off : .fine))
        }
        let hunch = journal.hunch(calendar: utc)
        XCTAssertEqual(hunch.offDays, 6)
        XCTAssertEqual(hunch.offAfterOld, 6)
        XCTAssertEqual(hunch.fineAfterOld, 0)
        XCTAssertTrue(hunch.isWorthShowing)
    }

    func testExportRoundTripsAndDefusesFormulas() throws {
        var journal = Journal()
        journal.foods = [Food(name: "=HYPERLINK(\"x\")", backSince: start)]
        XCTAssertEqual(try Transfer.journal(from: Transfer.json(journal)), journal)
        XCTAssertTrue(Transfer.csv(journal).contains("\"'=HYPERLINK(\"\"x\"\")\""))
    }
}
