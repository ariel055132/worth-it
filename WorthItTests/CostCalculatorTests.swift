import Foundation
import Testing
@testable import WorthIt

@Suite("CostCalculator")
struct CostCalculatorTests {
    let calculator = CostCalculator()
    let today = day(2026, 12, 20)

    @Test("購買當天算第 1 天")
    func purchaseDayCountsAsOneDay() throws {
        let item = try Item(name: "耳機", purchasePrice: 3000, purchaseDate: today, today: today)

        #expect(calculator.costDays(for: item, asOf: today) == 1)
        #expect(calculator.dailyCost(of: item, asOf: today) == 3000)
    }

    @Test("使用中的物品累計到今天")
    func inUseItemAccumulatesUntilAsOf() throws {
        let item = try Item(name: "筆電", purchasePrice: 30000, purchaseDate: day(2026, 12, 1), today: today)

        #expect(calculator.costDays(for: item, asOf: today) == 20)
        #expect(calculator.dailyCost(of: item, asOf: today) == 1500)
    }

    @Test("同一天的不同時間不影響天數")
    func timeOfDayDoesNotMatter() throws {
        let morning = Calendar.current.date(bySettingHour: 0, minute: 5, second: 0, of: day(2026, 12, 10))!
        let night = Calendar.current.date(bySettingHour: 23, minute: 55, second: 0, of: day(2026, 12, 11))!
        let item = try Item(name: "檯燈", purchasePrice: 800, purchaseDate: morning, today: night)

        #expect(calculator.costDays(for: item, asOf: night) == 2)
    }

    @Test("退役的物品只算到退役日，之後不再增加")
    func retiredItemStopsAtCostEndDate() throws {
        let item = try Item(name: "球鞋", purchasePrice: 1000, purchaseDate: day(2026, 12, 1), today: today)
        try item.markRetired(on: day(2026, 12, 10), today: today)

        #expect(calculator.costDays(for: item, asOf: today) == 10)
        #expect(calculator.costDays(for: item, asOf: day(2027, 6, 1)) == 10)
        #expect(calculator.dailyCost(of: item, asOf: today) == 100)
    }

    @Test("售出時扣除二手售價")
    func soldItemSubtractsResalePrice() throws {
        let item = try Item(name: "相機", purchasePrice: 20000, purchaseDate: day(2026, 12, 1), today: today)
        try item.markSold(on: day(2026, 12, 10), resalePrice: 15000, today: today)

        #expect(calculator.netCost(of: item) == 5000)
        #expect(calculator.dailyCost(of: item, asOf: today) == 500)
    }

    @Test("二手售價高於購買價時，淨成本為負數")
    func resaleAbovePurchaseGivesNegativeCost() throws {
        let item = try Item(name: "限量公仔", purchasePrice: 1000, purchaseDate: day(2026, 12, 1), today: today)
        try item.markSold(on: day(2026, 12, 4), resalePrice: 1400, today: today)

        #expect(calculator.netCost(of: item) == -400)
        #expect(calculator.dailyCost(of: item, asOf: today) == -100)
    }

    @Test("退役不扣二手售價")
    func retiredItemKeepsFullCost() throws {
        let item = try Item(name: "椅子", purchasePrice: 2000, purchaseDate: day(2026, 12, 1), today: today)
        try item.markRetired(on: day(2026, 12, 5), today: today)

        #expect(calculator.netCost(of: item) == 2000)
    }
}
