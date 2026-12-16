import XCTest
import SwiftData
@testable import ExpenseTracker

@MainActor
final class ExpenseTrackerTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!
    let cal = Calendar.current

    override func setUp() async throws {
        let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        container = try ModelContainer(for: Expense.self, configurations: config)
        context = container.mainContext
    }

    // MARK: helpers

    private func monthStart(offset: Int = 0) -> Date {
        cal.date(byAdding: .month, value: offset, to: MonthHelper.startOfMonth(.now))!
    }

    /// A date `day` days into the month `offset` months from now.
    private func date(monthOffset: Int = 0, day: Int = 5) -> Date {
        cal.date(byAdding: .day, value: day - 1, to: monthStart(offset: monthOffset))!
    }

    @discardableResult
    private func add(_ name: String, _ price: Decimal, _ type: ExpenseType = .other, monthOffset: Int = 0, day: Int = 5) -> Expense {
        let e = Expense(date: date(monthOffset: monthOffset, day: day), name: name, price: price, type: type)!
        context.insert(e)
        try! context.save()
        return e
    }

    private func expenses(monthOffset: Int = 0) -> [Expense] {
        try! context.fetch(FetchDescriptor<Expense>(predicate: MonthSummary.predicate(for: monthStart(offset: monthOffset))))
    }

    private func slice(_ type: ExpenseType, in list: [Expense]) -> CategorySlice? {
        MonthSummary(expenses: list).slices.first { $0.type == type }
    }

    // MARK: 1) adding

    func testAddedExpenseIsStoredWithAllFields() {
        let e = add("Milk", Decimal(string: "3.50")!, .groceries)
        let all = try! context.fetch(FetchDescriptor<Expense>())
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].id, e.id)
        XCTAssertEqual(all[0].name, "Milk")
        XCTAssertEqual(all[0].price, Decimal(string: "3.50")!)
        XCTAssertEqual(all[0].type, .groceries)
        XCTAssertEqual(all[0].date, date())
    }

    func testAddedExpenseAppearsInItsMonthOnly() {
        add("Milk", 4, .groceries, monthOffset: 0)
        XCTAssertEqual(expenses(monthOffset: 0).map(\.name), ["Milk"])
        XCTAssertTrue(expenses(monthOffset: -1).isEmpty)
        XCTAssertTrue(expenses(monthOffset: 1).isEmpty)
    }

    func testAddedExpenseCountsInMonthTotal() {
        add("A", Decimal(string: "10.25")!)
        add("B", Decimal(string: "4.75")!)
        XCTAssertEqual(MonthSummary(expenses: expenses()).total, 15)
    }

    func testAddedExpenseLandsInCorrectPieCategory() {
        add("Bus", 10, .transport)
        add("Pizza", 30, .dining)
        let list = expenses()
        XCTAssertEqual(slice(.transport, in: list)?.amount, 10)
        XCTAssertEqual(slice(.dining, in: list)?.amount, 30)
        XCTAssertNil(slice(.groceries, in: list))
        XCTAssertEqual(MonthSummary(expenses: list).slices.count, 2)
    }

    func testAddingToOneMonthDoesNotChangeAnotherMonth() {
        add("This month", 100)
        add("Last month", 7, .utilities, monthOffset: -1)
        XCTAssertEqual(MonthSummary(expenses: expenses(monthOffset: 0)).total, 100)
        XCTAssertEqual(MonthSummary(expenses: expenses(monthOffset: -1)).total, 7)
    }

    func testMonthBoundariesAreInclusiveStartExclusiveEnd() {
        let start = monthStart()
        let lastInstant = MonthHelper.endOfMonth(start).addingTimeInterval(-1)
        context.insert(Expense(date: start, name: "first", price: 1)!)
        context.insert(Expense(date: lastInstant, name: "last", price: 1)!)
        context.insert(Expense(date: MonthHelper.endOfMonth(start), name: "next month", price: 1)!)
        try! context.save()
        XCTAssertEqual(Set(expenses().map(\.name)), ["first", "last"])
        XCTAssertEqual(expenses(monthOffset: 1).map(\.name), ["next month"])
    }

    func testDefaultsAreTodayEmptyNameAndOtherType() {
        let e = Expense(price: 1)!
        XCTAssertEqual(e.type, .other)
        XCTAssertEqual(e.name, "")
        XCTAssertLessThan(abs(e.date.timeIntervalSinceNow), 5)
    }

    func testDecimalPriceKeepsExactValue() {
        add("a", Decimal(string: "0.10")!)
        add("b", Decimal(string: "0.20")!)
        XCTAssertEqual(MonthSummary(expenses: expenses()).total, Decimal(string: "0.30")!) // no Double rounding drift
    }

    // MARK: 2) removing

    func testRemovedExpenseIsGoneFromStore() {
        let e = add("Milk", 4, .groceries)
        let id = e.id
        context.delete(e)
        try! context.save()
        let remaining = try! context.fetch(FetchDescriptor<Expense>(predicate: #Predicate { $0.id == id }))
        XCTAssertTrue(remaining.isEmpty)
        XCTAssertTrue(try! context.fetch(FetchDescriptor<Expense>()).isEmpty)
    }

    func testRemovedExpenseIsRemovedFromMonthListTotalAndPie() {
        let keep = add("Bus", 10, .transport)
        let gone = add("Pizza", 30, .dining)
        context.delete(gone)
        try! context.save()
        let list = expenses()
        XCTAssertEqual(list.map(\.id), [keep.id])
        let summary = MonthSummary(expenses: list)
        XCTAssertEqual(summary.total, 10)
        XCTAssertNil(slice(.dining, in: list))
        XCTAssertEqual(slice(.transport, in: list)?.fraction, 1.0)
    }

    func testRemovingOnlyExpenseGivesEmptyMonthWithoutDivisionByZero() {
        let e = add("Only", 10)
        context.delete(e)
        try! context.save()
        let summary = MonthSummary(expenses: expenses())
        XCTAssertEqual(summary.total, 0)
        XCTAssertTrue(summary.slices.isEmpty)
    }

    func testRemovingFromOneMonthLeavesOtherMonthsUntouched() {
        let gone = add("Now", 5)
        add("Before", 8, .dining, monthOffset: -1)
        context.delete(gone)
        try! context.save()
        XCTAssertEqual(MonthSummary(expenses: expenses(monthOffset: -1)).total, 8)
    }

    func testRemovingOneOfTwoIdenticalExpensesRemovesExactlyOne() {
        let first = add("Coffee", 3, .dining)
        add("Coffee", 3, .dining)
        context.delete(first)
        try! context.save()
        XCTAssertEqual(expenses().count, 1)
        XCTAssertEqual(MonthSummary(expenses: expenses()).total, 3)
    }

    // MARK: 3) duplicates

    func testTwoIdenticalExpensesAreBothKeptAndListed() {
        let a = add("Coffee", 3, .dining)
        let b = add("Coffee", 3, .dining)
        XCTAssertNotEqual(a.id, b.id)
        XCTAssertEqual(expenses().count, 2)
        XCTAssertEqual(expenses().filter { $0.name == "Coffee" }.count, 2)
    }

    func testDuplicatesBothCountInTotalAndPie() {
        add("Coffee", 3, .dining)
        add("Coffee", 3, .dining)
        let list = expenses()
        XCTAssertEqual(MonthSummary(expenses: list).total, 6)
        XCTAssertEqual(slice(.dining, in: list)?.amount, 6)
    }

    // MARK: additional

    func testPieFractionsSumToOneAndMatchShares() {
        add("a", 25, .groceries)
        add("b", 75, .transport)
        let slices = MonthSummary(expenses: expenses()).slices
        XCTAssertEqual(slices.map(\.fraction).reduce(0, +), 1.0, accuracy: 1e-9)
        XCTAssertEqual(slices.first { $0.type == .groceries }?.fraction ?? 0, 0.25, accuracy: 1e-9)
        XCTAssertEqual(NumberFormat.percent(0.25), "25%")
    }

    func testEmptyMonthHasZeroTotalAndNoSlices() {
        let summary = MonthSummary(expenses: [])
        XCTAssertEqual(summary.total, 0)
        XCTAssertTrue(summary.slices.isEmpty)
    }

    func testModelRejectsZeroAndNegativePrice() {
        XCTAssertNil(Expense(price: 0))
        XCTAssertNil(Expense(price: -5))
    }

    func testModelEnforcesPriceRangeFinitenessAndNameLength() {
        XCTAssertNil(Expense(price: Decimal(string: "0.009")!))
        XCTAssertNil(Expense(price: Decimal(string: "1000000.01")!))
        XCTAssertNil(Expense(price: Decimal.nan))
        XCTAssertNotNil(Expense(price: Decimal(string: "0.01")!))
        XCTAssertNotNil(Expense(price: 1_000_000))
        XCTAssertNotNil(Expense(name: String(repeating: "x", count: 100), price: 1))
        XCTAssertNil(Expense(name: String(repeating: "x", count: 101), price: 1))
    }

    func testPriceParsingAcceptsOnlyPositiveNumbers() {
        XCTAssertEqual(ExpenseValidator.parsePrice("12.5"), Decimal(string: "12.5"))
        XCTAssertEqual(ExpenseValidator.parsePrice(" 7 "), 7)
        XCTAssertEqual(ExpenseValidator.parsePrice("0.01"), Decimal(string: "0.01"))
        XCTAssertEqual(ExpenseValidator.parsePrice("1000000"), 1_000_000)
        for bad in ["", "   ", "abc", "-3", "0", "0.00", "0.009", ".", "1.2.3", "$5", "1e3", "5,50", "1000000.01", "1000000000"] {
            XCTAssertNil(ExpenseValidator.parsePrice(bad), "should reject \"\(bad)\"")
        }
    }

    func testEmptyNameDisplaysUnnamedAndNamesAreSanitized() {
        XCTAssertEqual(Expense(name: "", price: 1)!.displayName, "Unnamed")
        XCTAssertEqual(Expense(name: "   ", price: 1)!.displayName, "Unnamed")
        XCTAssertEqual(ExpenseValidator.sanitizedName("  Milk \n"), "Milk")
        XCTAssertEqual(ExpenseValidator.sanitizedName(String(repeating: "x", count: 300)).count, ExpenseValidator.maxNameLength)
    }

    func testPlainNumberFormatHasNoCurrencySymbol() {
        XCTAssertEqual(NumberFormat.plain(Decimal(string: "1234.5")!), "1234.50")
        XCTAssertEqual(NumberFormat.plain(0), "0.00")
    }

    func testMonthSelectorListsLast12MonthsCurrentFirst() {
        let months = MonthHelper.lastMonths()
        XCTAssertEqual(months.count, 12)
        XCTAssertEqual(months.first, MonthHelper.startOfMonth(.now))
        XCTAssertEqual(months.last, monthStart(offset: -11))
    }

    func testRetentionPurgeDeletesOnlyRecordsOlderThan12Months() {
        let old = Expense(date: cal.date(byAdding: .month, value: -13, to: .now)!, name: "old", price: 1)!
        let recent = Expense(date: cal.date(byAdding: .month, value: -11, to: .now)!, name: "recent", price: 1)!
        let today = Expense(name: "today", price: 1)!
        [old, recent, today].forEach(context.insert)
        try! context.save()
        RetentionCleaner.purge(in: context)
        let names = Set(try! context.fetch(FetchDescriptor<Expense>()).map(\.name))
        XCTAssertEqual(names, ["recent", "today"])
    }

    func testAddDateRangeIsLast12MonthsThroughToday() {
        let now = Date.now
        let r = MonthHelper.allowedDateRange(now: now)
        XCTAssertEqual(r.upperBound, now)
        XCTAssertEqual(r.lowerBound, cal.startOfDay(for: MonthHelper.retentionCutoff(from: now)))
        XCTAssertTrue(r.contains(now))
        XCTAssertFalse(r.contains(cal.date(byAdding: .month, value: -13, to: now)!))
        XCTAssertFalse(r.contains(cal.date(byAdding: .day, value: 1, to: now)!))
    }

    func testDayFilterListsDaysAndFiltersIndependentlyOfSort() {
        add("a", 5, .other, day: 3)
        add("b", 50, .other, day: 3)
        add("c", 20, .other, day: 9)
        let all = try! context.fetch(FetchDescriptor<Expense>())
        let days = ExpenseListFilter.days(in: all)
        XCTAssertEqual(days.count, 2)
        XCTAssertEqual(ExpenseListFilter.filter(all, day: nil).count, 3)
        let day3 = days.last!
        let filtered = ExpenseListFilter.filter(all, day: day3)
        XCTAssertEqual(Set(filtered.map(\.name)), ["a", "b"])
        XCTAssertEqual(filtered.sorted { $0.price > $1.price }.first?.name, "b")
        XCTAssertTrue(ExpenseListFilter.filter(all, day: cal.date(byAdding: .day, value: 1, to: days.first!)).isEmpty)
    }

    // MARK: trend analysis

    private func analysis() -> TrendAnalysis {
        TrendAnalysis(expenses: try! context.fetch(FetchDescriptor<Expense>()), activeMonth: monthStart())
    }

    func testComparisonColorsAndPercentages() {
        add("a", 100, .groceries, monthOffset: -2)
        add("b", 100, .groceries, monthOffset: -1)   // avg of 2 baseline months = 100
        add("c", 40, .groceries)                      // -60% -> green
        var c = analysis().comparison(for: .groceries)
        XCTAssertEqual(c.text, "-60%"); XCTAssertEqual(c.level, .muchLower)

        add("d", 110, .groceries)                     // 150 -> +50% -> red
        c = analysis().comparison(for: .groceries)
        XCTAssertEqual(c.text, "+50%"); XCTAssertEqual(c.level, .muchHigher)

        add("e", 1, .groceries)                         // 151 -> still red
        add("f", 100, .transport)                     // no transport baseline
        XCTAssertEqual(analysis().comparison(for: .transport).level, .neutral)
        XCTAssertEqual(analysis().comparison(for: .transport).text, "n/a")
    }

    func testNeutralBetweenAndNoHistory() {
        add("a", 100, .dining, monthOffset: -1)
        add("b", 120, .dining)
        XCTAssertEqual(analysis().comparison(for: .dining).level, .neutral)
        XCTAssertEqual(analysis().comparison(for: nil).text, "+20%")

        let empty = TrendAnalysis(expenses: [], activeMonth: monthStart())
        XCTAssertEqual(empty.baselineCount, 0)
        XCTAssertTrue(empty.sharePoints.isEmpty)
        XCTAssertEqual(empty.comparison(for: nil).level, .neutral)
    }

    func testSharePointsSumToOnePerMonthAndSkipEmptyMonths() {
        add("a", 30, .groceries, monthOffset: -2)
        add("b", 70, .dining, monthOffset: -2)
        add("c", 10, .groceries)
        let a = analysis()
        let old = a.sharePoints.filter { $0.month == monthStart(offset: -2) }
        XCTAssertEqual(old.reduce(0) { $0 + $1.value }, 1, accuracy: 1e-9)
        XCTAssertEqual(old.first { $0.type == .groceries }?.value ?? 0, 0.3, accuracy: 1e-9)
        // month -1 has no spending: no points, no crash
        XCTAssertTrue(a.sharePoints.filter { $0.month == monthStart(offset: -1) }.isEmpty)
        XCTAssertEqual(a.totalPoints.count, 3)
    }

    // MARK: - RateLimiter

    func testRateLimiterFirstAllowedSecondBlockedThenAllowedAfterInterval() {
        var t: TimeInterval = 100
        var limiter = RateLimiter(now: { t })
        XCTAssertTrue(limiter.attempt())
        t += 0.5
        XCTAssertFalse(limiter.attempt())
        t += 0.5 // exactly 1.0s since the allowed attempt
        XCTAssertTrue(limiter.attempt())
    }

    func testRateLimiterBlockedAttemptsDoNotExtendWindow() {
        var t: TimeInterval = 0
        var limiter = RateLimiter(now: { t })
        XCTAssertTrue(limiter.attempt())
        t = 0.9
        XCTAssertFalse(limiter.attempt())
        t = 1.0 // 1.0s after the last ALLOWED attempt, only 0.1s after the blocked one
        XCTAssertTrue(limiter.attempt())
    }

    func testExpenseActionLimiterSharedAcrossActions() {
        let shared = ExpenseActionLimiter()
        XCTAssertTrue(shared.attempt())   // e.g. add
        XCTAssertFalse(shared.attempt())  // e.g. immediate delete
    }
}
