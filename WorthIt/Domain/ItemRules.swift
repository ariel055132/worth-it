import Foundation

/// 物品資料的唯一規則來源，`Item` 與 `ItemDraft` 都透過這裡檢查。
///
/// 狀態約束：
/// - `inUse`：沒有成本截止日，也沒有二手售價（由呼叫端傳入 nil）。
/// - `retired`：成本截止日必填。
/// - `sold`：成本截止日必填，二手售價必填（可為 0）。
///
/// 日期一律以 `calendar` 換算成「當天」比較，不比較時分秒。
///
/// 標為 `nonisolated`：SwiftData 的 `@Model` 類別不在 MainActor 上，需要能直接呼叫。
nonisolated struct ItemRules {
    private init() {}

    static func validate(
        name: String,
        purchasePrice: Decimal,
        purchaseDate: Date,
        status: ItemStatus,
        costEndDate: Date?,
        resalePrice: Decimal?,
        today: Date,
        calendar: Calendar
    ) -> [ItemValidationError] {
        var errors: [ItemValidationError] = []

        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            errors.append(.emptyName)
        }
        if purchasePrice < 0 {
            errors.append(.negativePurchasePrice)
        }

        let todayStart = calendar.startOfDay(for: today)
        let purchaseDay = calendar.startOfDay(for: purchaseDate)
        if purchaseDay > todayStart {
            errors.append(.futurePurchaseDate)
        }

        if status != .inUse {
            if let costEndDate {
                let endDay = calendar.startOfDay(for: costEndDate)
                if endDay > todayStart {
                    errors.append(.futureCostEndDate)
                }
                if endDay < purchaseDay {
                    errors.append(.costEndBeforePurchase)
                }
            } else {
                errors.append(.missingCostEndDate)
            }
        }

        if status == .sold {
            if let resalePrice {
                if resalePrice < 0 {
                    errors.append(.negativeResalePrice)
                }
            } else {
                errors.append(.missingResalePrice)
            }
        }

        return errors
    }
}
