import Foundation
import Testing
@testable import WorthIt

@Suite("ItemRules")
struct ItemRulesTests {
    let today = day(2026, 12, 20)

    func validate(
        name: String = "物品",
        purchasePrice: Decimal = 100,
        purchaseDate: Date? = nil,
        status: ItemStatus = .inUse,
        costEndDate: Date? = nil,
        resalePrice: Decimal? = nil
    ) -> [ItemValidationError] {
        ItemRules.validate(
            name: name,
            purchasePrice: purchasePrice,
            purchaseDate: purchaseDate ?? day(2026, 12, 1),
            status: status,
            costEndDate: costEndDate,
            resalePrice: resalePrice,
            today: today,
            calendar: .current
        )
    }

    @Test("合規的資料沒有錯誤")
    func validDataHasNoErrors() {
        #expect(validate().isEmpty)
        #expect(validate(status: .retired, costEndDate: day(2026, 12, 10)).isEmpty)
        #expect(validate(status: .sold, costEndDate: day(2026, 12, 10), resalePrice: 50).isEmpty)
    }

    @Test("購買價與二手售價可以是 0")
    func zeroPricesAreAllowed() {
        #expect(validate(purchasePrice: 0).isEmpty)
        #expect(validate(status: .sold, costEndDate: day(2026, 12, 10), resalePrice: 0).isEmpty)
    }

    @Test("購買日與截止日可以是今天，也可以是同一天")
    func boundaryDatesAreAllowed() {
        #expect(validate(purchaseDate: today).isEmpty)
        #expect(validate(purchaseDate: today, status: .retired, costEndDate: today).isEmpty)
    }

    @Test("基本欄位錯誤")
    func basicFieldErrors() {
        #expect(validate(name: " \n ") == [.emptyName])
        #expect(validate(purchasePrice: -1) == [.negativePurchasePrice])
        #expect(validate(purchaseDate: day(2026, 12, 21)) == [.futurePurchaseDate])
    }

    @Test("退役與售出必須有截止日")
    func archivedStatusRequiresCostEndDate() {
        #expect(validate(status: .retired) == [.missingCostEndDate])
        #expect(validate(status: .sold, resalePrice: 10) == [.missingCostEndDate])
    }

    @Test("截止日不可在未來，也不可早於購買日")
    func costEndDateRange() {
        #expect(validate(status: .retired, costEndDate: day(2026, 12, 21)) == [.futureCostEndDate])
        #expect(validate(status: .retired, costEndDate: day(2026, 11, 30)) == [.costEndBeforePurchase])
    }

    @Test("售出必須有二手售價，且不可為負")
    func soldRequiresValidResalePrice() {
        #expect(validate(status: .sold, costEndDate: day(2026, 12, 10)) == [.missingResalePrice])
        #expect(validate(status: .sold, costEndDate: day(2026, 12, 10), resalePrice: -1) == [.negativeResalePrice])
    }

    @Test("多個錯誤會一起回報")
    func reportsAllErrors() {
        let errors = validate(name: "", purchasePrice: -5, status: .sold)

        #expect(errors == [.emptyName, .negativePurchasePrice, .missingCostEndDate, .missingResalePrice])
    }
}
