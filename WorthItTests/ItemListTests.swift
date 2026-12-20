import Foundation
import SwiftData
import Testing
@testable import WorthIt

@Suite("物品清單：範圍、搜尋、排序與統計")
struct ItemListTests {
    let today = day(2026, 12, 20)
    let calculator = CostCalculator()

    /// 準備一組固定資料：
    /// - 筆電：30000，12/1 購入，使用中，3C → 日均 1500
    /// - 耳機：2000，12/11 購入，使用中，3C → 日均 200
    /// - 外套：4000，12/1 購入，使用中，服飾，備註「冬天」→ 日均 200
    /// - 舊手機：10000，12/1 購入，12/10 售出 6000 → 已封存
    struct Fixture {
        let context: ModelContext
        let tech: WorthIt.Category
        let clothing: WorthIt.Category
        let items: [Item]
    }

    func makeFixture() throws -> Fixture {
        let context = try makeContext()
        let tech = WorthIt.Category(name: "3C 電子", sortOrder: 0)
        let clothing = WorthIt.Category(name: "服飾配件", sortOrder: 1)
        context.insert(tech)
        context.insert(clothing)

        let laptop = try insertItem("筆電", price: 30000, purchased: day(2026, 12, 1), category: tech, in: context, today: today)
        let headphones = try insertItem("耳機", price: 2000, purchased: day(2026, 12, 11), category: tech, in: context, today: today)
        let jacket = try insertItem("外套", price: 4000, purchased: day(2026, 12, 1), note: "冬天", category: clothing, in: context, today: today)
        let oldPhone = try insertItem("舊手機", price: 10000, purchased: day(2026, 12, 1), category: tech, in: context, today: today)
        try oldPhone.markSold(on: day(2026, 12, 10), resalePrice: 6000, today: today)

        return Fixture(context: context, tech: tech, clothing: clothing, items: [laptop, headphones, jacket, oldPhone])
    }

    func names(_ query: ItemListQuery, _ scope: ItemListScope, _ fixture: Fixture) -> [String] {
        query.apply(to: fixture.items, scope: scope, calculator: calculator, asOf: today).map(\.name)
    }

    @Test("範圍：全部、分類、封存")
    func scopes() throws {
        let fixture = try makeFixture()
        let query = ItemListQuery(sortOrder: .name)

        #expect(Set(names(query, .allActive, fixture)) == ["筆電", "耳機", "外套"])
        #expect(Set(names(query, .category(fixture.tech), fixture)) == ["筆電", "耳機"])
        #expect(names(query, .archived, fixture) == ["舊手機"])
    }

    @Test("搜尋名稱、備註與分類名稱")
    func search() throws {
        let fixture = try makeFixture()

        #expect(names(ItemListQuery(searchText: "筆電"), .allActive, fixture) == ["筆電"])
        #expect(names(ItemListQuery(searchText: " 冬天 "), .allActive, fixture) == ["外套"])
        #expect(Set(names(ItemListQuery(searchText: "3c"), .allActive, fixture)) == ["筆電", "耳機"])
        #expect(names(ItemListQuery(searchText: "不存在"), .allActive, fixture).isEmpty)
    }

    @Test("依日均成本排序，相同時依名稱")
    func sortByDailyCost() throws {
        let fixture = try makeFixture()
        let lowest = names(ItemListQuery(sortOrder: .dailyCostLowest), .allActive, fixture)
        let highest = names(ItemListQuery(sortOrder: .dailyCostHighest), .allActive, fixture)

        // 外套與耳機日均都是 200，依名稱排序決定先後
        let tie = ["外套", "耳機"].sorted { $0.localizedStandardCompare($1) == .orderedAscending }
        #expect(lowest == tie + ["筆電"])
        #expect(highest == ["筆電"] + tie)
    }

    @Test("依購買日與價格排序")
    func sortByDateAndPrice() throws {
        let fixture = try makeFixture()

        #expect(names(ItemListQuery(sortOrder: .newestPurchase), .allActive, fixture).first == "耳機")
        #expect(names(ItemListQuery(sortOrder: .priceHighest), .allActive, fixture) == ["筆電", "外套", "耳機"])
    }

    @Test("統計只看範圍，不受搜尋影響")
    func summary() throws {
        let fixture = try makeFixture()
        let active = ItemListSummary.make(items: fixture.items, scope: .allActive, calculator: calculator, asOf: today)

        #expect(active.itemCount == 3)
        #expect(active.totalPurchaseCost == 36000)
        #expect(active.totalDailyCost == 1900)

        let archived = ItemListSummary.make(items: fixture.items, scope: .archived, calculator: calculator, asOf: today)
        #expect(archived.itemCount == 1)
        #expect(archived.totalDailyCost == 400)
    }
}
