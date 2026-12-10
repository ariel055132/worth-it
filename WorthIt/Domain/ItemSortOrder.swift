import Foundation

/// 物品清單的排序方式。
enum ItemSortOrder: String, CaseIterable {
    case dailyCostLowest
    case dailyCostHighest
    case newestPurchase
    case priceHighest
    case name
}
