import Foundation
import SwiftData

/// 一件擁有的物品。
///
/// 會影響成本的欄位只能透過方法修改，每次修改都經過 `ItemRules` 檢查，
/// 不會出現「使用中卻有二手售價」或「售出卻沒有截止日」這類矛盾資料。
@Model
final class Item {
    private(set) var name: String
    private(set) var purchasePrice: Decimal
    private(set) var purchaseDate: Date
    private var statusRawValue: String
    /// 成本累計截止日。使用中為 nil；退役或售出時為停止使用的那天。
    private(set) var costEndDate: Date?
    /// 二手售價，只有售出時才有值。
    private(set) var resalePrice: Decimal?
    var note: String
    var category: Category?
    private(set) var createdAt: Date

    var status: ItemStatus {
        ItemStatus(rawValue: statusRawValue) ?? .inUse
    }

    /// 建立一件使用中的物品。
    init(
        name: String,
        purchasePrice: Decimal,
        purchaseDate: Date,
        note: String = "",
        category: Category? = nil,
        today: Date = .now
    ) throws {
        try Item.check(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            status: .inUse, costEndDate: nil, resalePrice: nil, today: today
        )
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.purchasePrice = purchasePrice
        self.purchaseDate = purchaseDate
        self.statusRawValue = ItemStatus.inUse.rawValue
        self.costEndDate = nil
        self.resalePrice = nil
        self.note = note
        self.category = category
        self.createdAt = .now
    }

    func updateDetails(
        name: String,
        purchasePrice: Decimal,
        purchaseDate: Date,
        note: String,
        category: Category?,
        today: Date = .now
    ) throws {
        try Item.check(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            status: status, costEndDate: costEndDate, resalePrice: resalePrice, today: today
        )
        self.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.purchasePrice = purchasePrice
        self.purchaseDate = purchaseDate
        self.note = note
        self.category = category
    }

    /// 標記退役，成本累計到 `date` 為止。
    func markRetired(on date: Date, today: Date = .now) throws {
        try Item.check(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            status: .retired, costEndDate: date, resalePrice: nil, today: today
        )
        statusRawValue = ItemStatus.retired.rawValue
        costEndDate = date
        resalePrice = nil
    }

    /// 標記售出。已退役的物品保留原本的退役日作為成本截止日，閒置期間不再計入。
    func markSold(on date: Date, resalePrice: Decimal, today: Date = .now) throws {
        let endDate = (status == .retired ? costEndDate : nil) ?? date
        try Item.check(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            status: .sold, costEndDate: endDate, resalePrice: resalePrice, today: today
        )
        statusRawValue = ItemStatus.sold.rawValue
        costEndDate = endDate
        self.resalePrice = resalePrice
    }

    /// 改回使用中，清除截止日與二手售價。
    func markInUse() {
        statusRawValue = ItemStatus.inUse.rawValue
        costEndDate = nil
        resalePrice = nil
    }

    private static func check(
        name: String,
        purchasePrice: Decimal,
        purchaseDate: Date,
        status: ItemStatus,
        costEndDate: Date?,
        resalePrice: Decimal?,
        today: Date
    ) throws {
        let errors = ItemRules.validate(
            name: name, purchasePrice: purchasePrice, purchaseDate: purchaseDate,
            status: status, costEndDate: costEndDate, resalePrice: resalePrice,
            today: today, calendar: .current
        )
        if let first = errors.first {
            throw first
        }
    }
}
