import XCTest

// All Shared/ sources compile directly into this test target — no @testable import needed.

// MARK: - PeriodCalendarKeyTests

final class PeriodCalendarKeyTests: XCTestCase {

    // MARK: Helpers

    private func makeDate(year: Int, month: Int, day: Int,
                          hour: Int = 12, minute: Int = 0,
                          timeZone: TimeZone = .init(identifier: "UTC")!) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day; c.hour = hour; c.minute = minute
        return cal.date(from: c)!
    }

    private var utc: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        return cal
    }

    // MARK: - Daily

    func testDailyKey_normalDate() {
        let d = makeDate(year: 2026, month: 4, day: 24)
        XCTAssertEqual(Period.daily.calendarKey(for: d, calendar: utc), "2026-04-24")
    }

    func testDailyKey_leadingZeros() {
        let d = makeDate(year: 2026, month: 1, day: 5)
        XCTAssertEqual(Period.daily.calendarKey(for: d, calendar: utc), "2026-01-05")
    }

    func testDailyKey_endOfYear() {
        let d = makeDate(year: 2026, month: 12, day: 31)
        XCTAssertEqual(Period.daily.calendarKey(for: d, calendar: utc), "2026-12-31")
    }

    func testDailyKey_midnight() {
        // Stroke of midnight should belong to the new day.
        let d = makeDate(year: 2026, month: 4, day: 25, hour: 0, minute: 0)
        XCTAssertEqual(Period.daily.calendarKey(for: d, calendar: utc), "2026-04-25")
    }

    // MARK: - Weekly (ISO 8601)

    func testWeeklyKey_normalWeek() {
        // April 24, 2026 — ISO week 17 of 2026
        let d = makeDate(year: 2026, month: 4, day: 24)
        XCTAssertEqual(Period.weekly.calendarKey(for: d), "2026-W17")
    }

    func testWeeklyKey_leadingZero() {
        // Jan 5, 2026 — ISO week 2 (week 1 starts Dec 29, 2025)
        let d = makeDate(year: 2026, month: 1, day: 5)
        XCTAssertEqual(Period.weekly.calendarKey(for: d), "2026-W02")
    }

    func testWeeklyKey_isoYearBoundary() {
        // Dec 31, 2018 is Monday — the first day of ISO week 1 of 2019.
        let d = makeDate(year: 2018, month: 12, day: 31)
        XCTAssertEqual(Period.weekly.calendarKey(for: d), "2019-W01")
    }

    func testWeeklyKey_jan1_2018() {
        // Jan 1, 2018 is Monday — ISO week 1 of 2018.
        let d = makeDate(year: 2018, month: 1, day: 1)
        XCTAssertEqual(Period.weekly.calendarKey(for: d), "2018-W01")
    }

    func testWeeklyKey_consecutiveDaysSameWeek() {
        // April 27 and April 28 are both in week 18, 2026.
        let d1 = makeDate(year: 2026, month: 4, day: 27)
        let d2 = makeDate(year: 2026, month: 4, day: 28)
        XCTAssertEqual(Period.weekly.calendarKey(for: d1),
                       Period.weekly.calendarKey(for: d2))
    }

    // MARK: - Monthly

    func testMonthlyKey_normalMonth() {
        let d = makeDate(year: 2026, month: 4, day: 24)
        XCTAssertEqual(Period.monthly.calendarKey(for: d, calendar: utc), "2026-04")
    }

    func testMonthlyKey_leadingZero() {
        let d = makeDate(year: 2026, month: 1, day: 15)
        XCTAssertEqual(Period.monthly.calendarKey(for: d, calendar: utc), "2026-01")
    }

    func testMonthlyKey_december() {
        let d = makeDate(year: 2026, month: 12, day: 31)
        XCTAssertEqual(Period.monthly.calendarKey(for: d, calendar: utc), "2026-12")
    }

    // MARK: - Yearly

    func testYearlyKey() {
        let d = makeDate(year: 2026, month: 4, day: 24)
        XCTAssertEqual(Period.yearly.calendarKey(for: d, calendar: utc), "2026")
    }

    func testYearlyKey_jan1() {
        let d = makeDate(year: 2026, month: 1, day: 1)
        XCTAssertEqual(Period.yearly.calendarKey(for: d, calendar: utc), "2026")
    }

    // MARK: - All-time

    func testAllTimeKey_isAlwaysFixed() {
        let d1 = makeDate(year: 2026, month: 4, day: 24)
        let d2 = makeDate(year: 1970, month: 1,  day: 1)
        XCTAssertEqual(Period.allTime.calendarKey(for: d1), "all-time")
        XCTAssertEqual(Period.allTime.calendarKey(for: d2), "all-time")
    }

    // MARK: - Key uniqueness

    func testCalendarKeys_areDistinctAcrossPeriods() {
        // All five periods should produce distinct key strings for the same date
        // (coarse sanity check that formatting didn't accidentally collide).
        let d = makeDate(year: 2026, month: 4, day: 24)
        let keys = Period.allCases.map { $0.calendarKey(for: d, calendar: utc) }
        XCTAssertEqual(Set(keys).count, Period.allCases.count)
    }
}

// MARK: - SnapshotStoreTests

final class SnapshotStoreTests: XCTestCase {

    private var tempDir: URL!

    override func setUp() {
        super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try! FileManager.default.createDirectory(
            at: tempDir, withIntermediateDirectories: true)
        SnapshotStore.snapshotsFileURL = tempDir.appendingPathComponent("snapshots.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: tempDir)
        super.tearDown()
    }

    // MARK: Helpers

    private func makeDate(year: Int, month: Int, day: Int, hour: Int = 12) -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        var c = DateComponents()
        c.year = year; c.month = month; c.day = day; c.hour = hour
        return cal.date(from: c)!
    }

    /// Asserts that the profit for `period` in `profits` is nil (baseline just set).
    private func assertProfitNil(_ profits: [Period: Double?], _ period: Period,
                                 _ message: String = "",
                                 file: StaticString = #file, line: UInt = #line) {
        guard let outerValue = profits[period] else {
            XCTFail("Key \(period) missing from profits dict. \(message)", file: file, line: line)
            return
        }
        XCTAssertNil(outerValue, message, file: file, line: line)
    }

    /// Asserts that the profit for `period` equals `expected` within `accuracy`.
    private func assertProfit(_ profits: [Period: Double?], _ period: Period,
                              _ expected: Double, accuracy: Double = 0.001,
                              _ message: String = "",
                              file: StaticString = #file, line: UInt = #line) {
        guard let outerValue = profits[period] else {
            XCTFail("Key \(period) missing from profits dict. \(message)", file: file, line: line)
            return
        }
        guard let value = outerValue else {
            XCTFail("Profit for \(period) is nil, expected \(expected). \(message)",
                    file: file, line: line)
            return
        }
        XCTAssertEqual(value, expected, accuracy: accuracy, message, file: file, line: line)
    }

    // MARK: - First run

    func testFirstRun_snapshotPeriodsReturnNil() {
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0,
            unrealizedProfitLoss: 50.0,
            now: makeDate(year: 2026, month: 4, day: 24)
        )
        assertProfitNil(profits, .daily,   "First run: daily should be nil")
        assertProfitNil(profits, .weekly,  "First run: weekly should be nil")
        assertProfitNil(profits, .monthly, "First run: monthly should be nil")
        assertProfitNil(profits, .yearly,  "First run: yearly should be nil")
    }

    func testFirstRun_allTimeIsAlwaysLive() {
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0,
            unrealizedProfitLoss: 50.0,
            now: makeDate(year: 2026, month: 4, day: 24)
        )
        assertProfit(profits, .allTime, 50.0)
    }

    func testFirstRun_allTimeNegative() {
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 900.0,
            unrealizedProfitLoss: -100.0,
            now: makeDate(year: 2026, month: 4, day: 24)
        )
        assertProfit(profits, .allTime, -100.0)
    }

    // MARK: - Second call, same period

    func testSecondCall_samePeriod_returnsComputedProfit() {
        let now = makeDate(year: 2026, month: 4, day: 24)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: now)
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1050.0, unrealizedProfitLoss: 0, now: now)

        assertProfit(profits, .daily,   50.0)
        assertProfit(profits, .weekly,  50.0)
        assertProfit(profits, .monthly, 50.0)
        assertProfit(profits, .yearly,  50.0)
    }

    func testSecondCall_negativeProfit() {
        let now = makeDate(year: 2026, month: 4, day: 24)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: now)
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 950.0, unrealizedProfitLoss: -50.0, now: now)

        assertProfit(profits, .daily, -50.0)
    }

    func testSecondCall_zeroProfitIsNotNil() {
        // A computed profit of exactly 0.0 should NOT be nil.
        let now = makeDate(year: 2026, month: 4, day: 24)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: now)
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: now)

        guard let outerDaily = profits[.daily] else {
            XCTFail("daily key missing"); return
        }
        XCTAssertNotNil(outerDaily, "0.0 profit should be .some(0.0), not nil")
        assertProfit(profits, .daily, 0.0)
    }

    // MARK: - Day rollover

    func testDayRollover_resetsDaily_notWeeklyOrMonthly() {
        // Apr 24 (Fri, week 17) → Apr 25 (Sat, week 17), same month & year.
        let day1 = makeDate(year: 2026, month: 4, day: 24)
        let day2 = makeDate(year: 2026, month: 4, day: 25)

        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: day1)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1050.0, unrealizedProfitLoss: 0, now: day1)

        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1100.0, unrealizedProfitLoss: 0, now: day2)

        assertProfitNil(profits, .daily,   "New day — daily baseline just reset")
        assertProfit(profits, .weekly,  100.0, "Same ISO week — 1100 − 1000")
        assertProfit(profits, .monthly, 100.0, "Same month — 1100 − 1000")
        assertProfit(profits, .yearly,  100.0, "Same year — 1100 − 1000")
    }

    // MARK: - Week rollover

    func testWeekRollover_resetsWeekly_notMonthly() {
        // Week 17 ends Sun Apr 26; week 18 starts Mon Apr 27. Both are in April.
        let week17 = makeDate(year: 2026, month: 4, day: 24)  // Fri, week 17
        let week18 = makeDate(year: 2026, month: 4, day: 27)  // Mon, week 18

        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: week17)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1050.0, unrealizedProfitLoss: 0, now: week17)

        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1100.0, unrealizedProfitLoss: 0, now: week18)

        assertProfitNil(profits, .weekly, "New ISO week — weekly baseline just reset")
        assertProfit(profits, .monthly, 100.0, "Same month (April) — 1100 − 1000")
    }

    // MARK: - Month rollover

    func testMonthRollover_resetsMonthly_notYearly() {
        let april = makeDate(year: 2026, month: 4, day: 24)
        let may   = makeDate(year: 2026, month: 5, day: 1)

        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: april)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1050.0, unrealizedProfitLoss: 0, now: april)

        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1200.0, unrealizedProfitLoss: 0, now: may)

        assertProfitNil(profits, .monthly, "New month — monthly baseline just reset")
        assertProfit(profits, .yearly, 200.0, "Same year — 1200 − 1000")
    }

    // MARK: - Persistence across simulated process restarts

    func testPersistence_acrossSimulatedProcessRestart() {
        let now = makeDate(year: 2026, month: 4, day: 24)

        // "Process 1": establish baseline.
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 0, now: now)

        // "Process 2": reads the same on-disk JSON (snapshotsFileURL unchanged).
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1080.0, unrealizedProfitLoss: 0, now: now)

        assertProfit(profits, .daily,  80.0)
        assertProfit(profits, .weekly, 80.0)
    }

    // MARK: - All-time is always live

    func testAllTime_usesLiveUnrealizedPL_notSnapshot() {
        let now = makeDate(year: 2026, month: 4, day: 24)
        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 1000.0, unrealizedProfitLoss: 10.0, now: now)
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 1100.0, unrealizedProfitLoss: 99.0, now: now)

        // Should be 99.0 (the live API value), not 100.0 (1100 − 1000).
        assertProfit(profits, .allTime, 99.0)
    }

    // MARK: - ISO year-boundary edge case

    func testWeeklyKey_dec31_2018_and_jan1_2019_shareISOwWeek() {
        // Dec 31, 2018 (Mon) is the first day of ISO week 2019-W01.
        // Jan 1, 2019 (Tue) is in the same week.
        let dec31 = makeDate(year: 2018, month: 12, day: 31)
        let jan1  = makeDate(year: 2019, month: 1,  day: 1)

        _ = SnapshotStore.updateAndComputeProfits(
            totalValue: 500.0, unrealizedProfitLoss: 0, now: dec31)
        let profits = SnapshotStore.updateAndComputeProfits(
            totalValue: 550.0, unrealizedProfitLoss: 0, now: jan1)

        assertProfit(profits, .weekly, 50.0,
                     "Dec 31 2018 and Jan 1 2019 share ISO week 2019-W01")
    }
}
