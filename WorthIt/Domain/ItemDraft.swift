import Foundation

/// 新增／編輯表單的暫存資料。按取消時不會動到原本的物品。
///
/// 檢查規則來自 `ItemRules`，與 `Item` 共用同一套。
struct ItemDraft {
    var name: String
    var purchasePrice: Decimal
    var purchaseDate: Date
    var status: ItemStatus
    /// 成本截止日。只有狀態為退役或售出時才會寫入物品。
    var costEndDate: Date
    /// 二手售價。只有狀態為售出時才會寫入物品。
    var resalePrice: Decimal
    var note: String
    var category: Category?

    init(item: Item?, today: Date) {
        name = item?.name ?? ""
        purchasePrice = item?.purchasePrice ?? 0
        purchaseDate = item?.purchaseDate ?? today
        status = item?.status ?? .inUse
        costEndDate = item?.costEndDate ?? today
        resalePrice = item?.resalePrice ?? 0
        note = item?.note ?? ""
        category = item?.category
    }

    func validationErrors(today: Date) -> [ItemValidationError] {
        ItemRules.validate(
            name: name,
            purchasePrice: purchasePrice,
            purchaseDate: purchaseDate,
            status: status,
            costEndDate: status == .inUse ? nil : costEndDate,
            resalePrice: status == .sold ? resalePrice : nil,
            today: today,
            calendar: .current
        )
    }

    /// 把表單內容寫回既有物品。整份表單先通過檢查才會開始修改，失敗時物品保持原樣。
    func apply(to item: Item, today: Date) throws {
        try throwFirstError(today: today)
        // 先改回使用中，避免舊的截止日擋住新的購買日；最後再設定表單指定的狀態。
        item.markInUse()
        try item.updateDetails(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            note: note, category: category, today: today
        )
        try applyStatus(to: item, today: today)
    }

    /// 依表單內容建立新物品（尚未加入資料庫）。
    func makeItem(today: Date) throws -> Item {
        try throwFirstError(today: today)
        let item = try Item(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            note: note, category: category, today: today
        )
        try applyStatus(to: item, today: today)
        return item
    }

    private func throwFirstError(today: Date) throws {
        if let first = validationErrors(today: today).first {
            throw first
        }
    }

    private func applyStatus(to item: Item, today: Date) throws {
        switch status {
        case .inUse:
            item.markInUse()
        case .retired:
            try item.markRetired(on: costEndDate, today: today)
        case .sold:
            try item.markSold(on: costEndDate, resalePrice: resalePrice, today: today)
        }
    }
}
