import Foundation
import Testing
@testable import WorthIt

@Suite("ItemDraft")
struct ItemDraftTests {
    let today = day(2026, 12, 20)

    @Test("新增表單的預設值")
    func defaultsForNewItem() {
        let draft = ItemDraft(item: nil, today: today)

        #expect(draft.name == "")
        #expect(draft.purchasePrice == 0)
        #expect(draft.purchaseDate == today)
        #expect(draft.status == .inUse)
        #expect(draft.costEndDate == today)
        #expect(draft.resalePrice == 0)
    }

    @Test("編輯表單帶入既有物品的資料")
    func loadsExistingItem() throws {
        let item = try Item(name: "吉他", purchasePrice: 8000, purchaseDate: day(2026, 12, 1), note: "二手", today: today)
        try item.markSold(on: day(2026, 12, 15), resalePrice: 6000, today: today)

        let draft = ItemDraft(item: item, today: today)

        #expect(draft.name == "吉他")
        #expect(draft.purchasePrice == 8000)
        #expect(draft.status == .sold)
        #expect(draft.costEndDate == day(2026, 12, 15))
        #expect(draft.resalePrice == 6000)
        #expect(draft.note == "二手")
    }

    @Test("使用中時忽略截止日與二手售價的檢查")
    func inUseIgnoresArchivedFields() {
        var draft = ItemDraft(item: nil, today: today)
        draft.name = "書桌"
        draft.costEndDate = day(2027, 1, 1)
        draft.resalePrice = -10

        #expect(draft.validationErrors(today: today).isEmpty)
    }

    @Test("依表單建立已售出的物品")
    func makeSoldItem() throws {
        var draft = ItemDraft(item: nil, today: today)
        draft.name = "螢幕"
        draft.purchasePrice = 6000
        draft.purchaseDate = day(2026, 12, 1)
        draft.status = .sold
        draft.costEndDate = day(2026, 12, 10)
        draft.resalePrice = 4000

        let item = try draft.makeItem(today: today)

        #expect(item.status == .sold)
        #expect(item.costEndDate == day(2026, 12, 10))
        #expect(item.resalePrice == 4000)
    }

    @Test("表單不合規則時不建立物品")
    func makeItemFailsOnInvalidDraft() {
        let draft = ItemDraft(item: nil, today: today)

        #expect(throws: ItemValidationError.emptyName) {
            try draft.makeItem(today: today)
        }
    }

    @Test("寫回時可以把購買日移到舊截止日之後")
    func applyAllowsMovingPurchaseDatePastOldEndDate() throws {
        let item = try Item(name: "背包", purchasePrice: 1500, purchaseDate: day(2026, 12, 1), today: today)
        try item.markRetired(on: day(2026, 12, 5), today: today)

        var draft = ItemDraft(item: item, today: today)
        draft.purchaseDate = day(2026, 12, 8)
        draft.costEndDate = day(2026, 12, 18)
        try draft.apply(to: item, today: today)

        #expect(item.purchaseDate == day(2026, 12, 8))
        #expect(item.status == .retired)
        #expect(item.costEndDate == day(2026, 12, 18))
    }

    @Test("寫回失敗時，物品保持原樣")
    func applyFailureLeavesItemUnchanged() throws {
        let item = try Item(name: "背包", purchasePrice: 1500, purchaseDate: day(2026, 12, 1), today: today)
        try item.markSold(on: day(2026, 12, 5), resalePrice: 500, today: today)

        var draft = ItemDraft(item: item, today: today)
        draft.name = "新名字"
        draft.resalePrice = -1

        #expect(throws: ItemValidationError.negativeResalePrice) {
            try draft.apply(to: item, today: today)
        }
        #expect(item.name == "背包")
        #expect(item.status == .sold)
        #expect(item.resalePrice == 500)
    }
}
