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

    /// Exactly what version 0.1 wrote to journal.json.
    func testDataSavedByVersion01StillDecodes() throws {
        let saved = """
        {
          "checkIns" : [ { "date" : 821692800,
              "factors" : [ "Alcohol", "Fragrance", "Night shift", "Period", "Poor sleep", "Stress" ],
              "id" : "2BCDA271-D670-4C98-8447-321A054CE9D7", "mood" : "off" } ],
          "dishes" : [
            { "approximate" : true, "cookingEnded" : 821692800, "cooling" : "inThePot",
              "id" : "59935A62-7A26-4382-BCC3-0CB081280582", "leftOutHours" : 1, "name" : "Chili",
              "segments" : [ { "start" : 821696400, "storage" : "fridge" } ], "tubs" : 1 },
            { "approximate" : false, "cookingEnded" : 821692800, "cooling" : "shallowTubs",
              "id" : "04D85706-D91C-4276-8555-C13D9ACAE67D", "leftOutHours" : 0, "name" : "New batch",
              "segments" : [ { "start" : 821692800, "storage" : "freezer" } ], "tubs" : 1 },
            { "approximate" : true, "closedAt" : 821728800, "cookingEnded" : 821692800, "cooling" : "inThePot",
              "id" : "9A3E7BD9-E4EC-41F5-9BD1-B1671653D3BE", "leftOutHours" : 1, "name" : "Chili", "outcome" : "ate",
              "segments" : [ { "start" : 821696400, "storage" : "fridge" } ], "tubs" : 1 } ],
          "foods" : [
            { "backSince" : 821692800, "id" : "F8F4F190-2888-44C9-A757-7B323BDEAF8D", "name" : "Tomato" },
            { "id" : "6D0903C0-0C38-48B0-A680-9DF7B2E1C911", "name" : "Cheese" } ]
        }
        """
        let journal = try Transfer.journal(from: Data(saved.utf8))
        XCTAssertEqual(journal.dishes.count, 3)
        XCTAssertEqual(journal.foods.count, 2)
        XCTAssertEqual(journal.customFactors, [])
        XCTAssertEqual(journal.checkIns[0].factors,
                       ["alcohol", "fragrance", "nightShift", "period", "poorSleep", "stress"])
        XCTAssertEqual(try Transfer.journal(from: Transfer.json(journal)), journal)
    }

    func testAnUnrelatedFileIsNotTakenForAnEmptyJournal() {
        XCTAssertThrowsError(try Transfer.journal(from: Data("{}".utf8)))
    }

    func testBuiltInFactorIdsNeverChange() {
        XCTAssertEqual(BuiltInFactor.allCases.map(\.rawValue),
                       ["poorSleep", "stress", "period", "nightShift", "alcohol", "fragrance"])
    }

    func testCustomFactors() throws {
        var journal = Journal()
        XCTAssertTrue(journal.addCustomFactor("  Long flight "))
        XCTAssertFalse(journal.addCustomFactor("long flight"))
        XCTAssertFalse(journal.addCustomFactor("   "))
        XCTAssertEqual(journal.customFactors, ["Long flight"])
        // A custom factor that matches an old label is not mistaken for a built-in one.
        journal.checkIns = [CheckIn(date: start, mood: .fine, factors: [Factor.custom("Stress")])]
        XCTAssertEqual(try Transfer.journal(from: Transfer.json(journal)), journal)
        XCTAssertEqual(Factor.customName(journal.checkIns[0].factors[0]), "Stress")
        journal.removeCustomFactor("Long flight")
        XCTAssertEqual(journal.customFactors, [])
    }

    func testAnUnnamedBatchStoresNoEnglishName() {
        var journal = Journal()
        journal.saveBatch(name: "  ", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 1, freezerTubs: 0)
        XCTAssertEqual(journal.dishes[0].name, "")
    }

    func testEditingTimesKeepsMovesInOrder() {
        var journal = Journal()
        journal.saveBatch(name: "Stew", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 1, freezerTubs: 0)
        let id = journal.dishes[0].id
        journal.move(id, to: .freezer, at: later(10))
        XCTAssertTrue(journal.editDish(id, name: " Beef stew ", cookingEnded: later(-5), cooling: .inThePot,
                                       leftOutHours: 1, approximate: true))
        XCTAssertEqual(journal.dishes[0].name, "Beef stew")
        XCTAssertEqual(HistaClock.read(journal.dishes[0], at: later(20)).fridgeHours, 14, accuracy: 0.01)
        journal.editDish(id, name: "Beef stew", cookingEnded: later(12), cooling: .shallowTubs,
                         leftOutHours: 0, approximate: false)
        XCTAssertEqual(journal.dishes[0].segments.map(\.start), [later(12), later(12)])
    }

    func testUndoPutsTheTubBack() {
        var journal = Journal()
        journal.saveBatch(name: "Chili", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 2, freezerTubs: 0)
        let original = journal
        let first = journal.finishTub(journal.dishes[0].id, tossed: false, at: later(1))!
        XCTAssertTrue(journal.undoFinish(first))
        XCTAssertEqual(journal, original)
        XCTAssertFalse(journal.undoFinish(first))

        // Undo the first of two after the second also finished the dish.
        let a = journal.finishTub(journal.dishes[0].id, tossed: false, at: later(1))!
        let b = journal.finishTub(journal.dishes[0].id, tossed: true, at: later(2))!
        XCTAssertTrue(journal.undoFinish(a))
        XCTAssertEqual(journal.openDishes(at: later(3)).map(\.tubs), [1])
        XCTAssertEqual(journal.history.count, 1)
        XCTAssertTrue(journal.undoFinish(b))
        XCTAssertEqual(journal.history.count, 0)
        XCTAssertEqual(journal.openDishes(at: later(3)).map(\.tubs).reduce(0, +), 2)
    }

    func testHistoryIsNewestFirst() {
        var journal = Journal()
        journal.saveBatch(name: "A", cookingEnded: start, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 2, freezerTubs: 0)
        let id = journal.dishes[0].id
        journal.finishTub(id, tossed: false, at: later(1))
        journal.finishTub(id, tossed: true, at: later(2))
        XCTAssertEqual(journal.history.map(\.outcome), [.tossed, .ate])
    }

    func testEatFirstSkipsFreezeOrTossAndTheFreezer() {
        var journal = Journal()
        journal.dishes = [
            Dish(name: "Old", cookingEnded: later(-40)),
            Dish(name: "Middle", cookingEnded: later(-20)),
            Dish(name: "New", cookingEnded: start),
            Dish(name: "Frozen", cookingEnded: later(-30), storage: .freezer),
        ]
        XCTAssertEqual(journal.eatFirst(at: start)?.name, "Middle")
    }

    func testMascotIsNeverCheerfulOnAFlareDay() {
        for band in Band.allCases {
            XCTAssertNotEqual(MascotFace(band: band, flareDay: true), .happy)
            XCTAssertNotEqual(MascotFace(band: band, flareDay: true), .meh)
        }
        XCTAssertEqual(MascotFace(band: .fresh, flareDay: false), .happy)
        var journal = Journal()
        journal.checkIns = [CheckIn(date: later(0), mood: .flare)]
        XCTAssertTrue(journal.isFlareDay(later(1), calendar: utc))
        XCTAssertFalse(journal.isFlareDay(later(48), calendar: utc))
    }

    func testFillLevelAndSafetyLimit() {
        let dish = Dish(name: "Soup", cookingEnded: start)
        XCTAssertEqual(HistaClock.read(dish, at: start).fillLevel, 0)
        XCTAssertEqual(HistaClock.read(dish, at: later(19.2)).fillLevel, 0.5, accuracy: 0.001)
        let old = HistaClock.read(dish, at: later(96))
        XCTAssertEqual(old.safetyLimit, .tooLongInFridge)
        XCTAssertEqual(old.fillLevel, 1)
        let leftOut = Dish(name: "Rice", cookingEnded: start, leftOutHours: 3)
        XCTAssertEqual(HistaClock.read(leftOut, at: later(3)).safetyLimit, .leftOut)
    }

    func testRemindersFollowTheDataAndNeverNameFoodAtCheckIn() {
        var journal = Journal()
        let now = later(0) // 08:00 UTC
        var settings = ReminderSettings()
        XCTAssertEqual(ReminderPlanner.plan(journal, settings: settings, now: now, calendar: utc), [])
        settings.eatFirst = true
        settings.checkIn = true
        journal.saveBatch(name: "Soup", cookingEnded: now, cooling: .shallowTubs, leftOutHours: 0,
                          approximate: false, fridgeTubs: 1, freezerTubs: 0)
        let id = journal.dishes[0].id
        let plan = ReminderPlanner.plan(journal, settings: settings, now: now, calendar: utc)
        XCTAssertEqual(plan.first?.kind, .eatFirst(dishID: id, name: "Soup"))
        XCTAssertEqual(plan.filter { $0.kind == .checkIn }.count, ReminderPlanner.days)
        XCTAssertTrue(plan.contains { $0.kind == .reviewFridge })
        XCTAssertLessThanOrEqual(plan.count, 64)
        XCTAssertTrue(plan.allSatisfy { $0.date > now })
        XCTAssertEqual(plan.map(\.date), plan.map(\.date).sorted())

        journal.checkIns.append(CheckIn(date: now, mood: .fine))
        journal.finishTub(id, tossed: false, at: now)
        let after = ReminderPlanner.plan(journal, settings: settings, now: now, calendar: utc)
        XCTAssertEqual(after.count, ReminderPlanner.days - 1)
        XCTAssertTrue(after.allSatisfy { $0.kind == .checkIn })
    }
}
