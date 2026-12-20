import Foundation
import Testing
@testable import WorthIt

@Suite("Item 狀態變化")
struct ItemTests {
    let today = day(2026, 12, 20)

    func makeItem() throws -> Item {
        try Item(name: "  手錶  ", purchasePrice: 5000, purchaseDate: day(2026, 12, 1), today: today)
    }

    @Test("新物品為使用中，名稱去除前後空白")
    func newItemIsInUse() throws {
        let item = try makeItem()

        #expect(item.status == .inUse)
        #expect(item.name == "手錶")
        #expect(item.costEndDate == nil)
        #expect(item.resalePrice == nil)
    }

    @Test("建立時檢查資料，不合規則就丟出錯誤")
    func initValidates() {
        #expect(throws: ItemValidationError.emptyName) {
            try Item(name: "   ", purchasePrice: 100, purchaseDate: today, today: today)
        }
        #expect(throws: ItemValidationError.futurePurchaseDate) {
            try Item(name: "預購", purchasePrice: 100, purchaseDate: day(2026, 12, 21), today: today)
        }
    }

    @Test("標記退役會設定截止日，不帶二手售價")
    func markRetired() throws {
        let item = try makeItem()
        try item.markRetired(on: day(2026, 12, 10), today: today)

        #expect(item.status == .retired)
        #expect(item.costEndDate == day(2026, 12, 10))
        #expect(item.resalePrice == nil)
    }

    @Test("使用中直接售出，截止日為售出日")
    func markSoldFromInUse() throws {
        let item = try makeItem()
        try item.markSold(on: day(2026, 12, 15), resalePrice: 3000, today: today)

        #expect(item.status == .sold)
        #expect(item.costEndDate == day(2026, 12, 15))
        #expect(item.resalePrice == 3000)
    }

    @Test("先退役再售出，保留原本的退役日")
    func markSoldAfterRetiredKeepsRetiredDate() throws {
        let item = try makeItem()
        try item.markRetired(on: day(2026, 12, 10), today: today)
        try item.markSold(on: day(2026, 12, 20), resalePrice: 3000, today: today)

        #expect(item.status == .sold)
        #expect(item.costEndDate == day(2026, 12, 10))
        #expect(item.resalePrice == 3000)
    }

    @Test("改回使用中，清除截止日與二手售價")
    func markInUseClearsEndDateAndResale() throws {
        let item = try makeItem()
        try item.markSold(on: day(2026, 12, 15), resalePrice: 3000, today: today)
        item.markInUse()

        #expect(item.status == .inUse)
        #expect(item.costEndDate == nil)
        #expect(item.resalePrice == nil)
    }

    @Test("狀態變化不合規則時丟出錯誤，物品保持原樣")
    func invalidTransitionLeavesItemUnchanged() throws {
        let item = try makeItem()

        #expect(throws: ItemValidationError.costEndBeforePurchase) {
            try item.markRetired(on: day(2026, 11, 30), today: today)
        }
        #expect(throws: ItemValidationError.negativeResalePrice) {
            try item.markSold(on: day(2026, 12, 15), resalePrice: -1, today: today)
        }
        #expect(item.status == .inUse)
        #expect(item.costEndDate == nil)
        #expect(item.resalePrice == nil)
    }

    @Test("修改資料時，購買日不可晚於既有的截止日")
    func updateDetailsRespectsCostEndDate() throws {
        let item = try makeItem()
        try item.markRetired(on: day(2026, 12, 10), today: today)

        #expect(throws: ItemValidationError.costEndBeforePurchase) {
            try item.updateDetails(
                name: "手錶", purchasePrice: 5000, purchaseDate: day(2026, 12, 11),
                note: "", category: nil, today: today
            )
        }
        #expect(item.purchaseDate == day(2026, 12, 1))
    }
}
