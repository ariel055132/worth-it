import Foundation

/// 物品資料不符合規則時的原因。
enum ItemValidationError: Error, Equatable {
    case emptyName
    case negativePurchasePrice
    case futurePurchaseDate
    case missingCostEndDate
    case futureCostEndDate
    case costEndBeforePurchase
    case missingResalePrice
    case negativeResalePrice
}
