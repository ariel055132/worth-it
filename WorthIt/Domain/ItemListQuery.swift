import Foundation
import SwiftData

/// 物品清單的搜尋與排序條件。顯示範圍由 `ItemListScope` 提供，這裡不另外保存。
struct ItemListQuery {
    var searchText: String = ""
    var sortOrder: ItemSortOrder = .dailyCostLowest

    func apply(
        to items: [Item],
        scope: ItemListScope,
        calculator: CostCalculator,
        asOf: Date
    ) -> [Item] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = items.filter { item in
            scope.includes(item) && (keyword.isEmpty || matches(item, keyword: keyword))
        }

        var dailyCosts: [PersistentIdentifier: Decimal] = [:]
        for item in filtered {
            dailyCosts[item.persistentModelID] = calculator.dailyCost(of: item, asOf: asOf)
        }

        return filtered.sorted { lhs, rhs in
            switch sortOrder {
            case .dailyCostLowest:
                let (l, r) = (dailyCosts[lhs.persistentModelID]!, dailyCosts[rhs.persistentModelID]!)
                return l == r ? isOrderedByName(lhs, rhs) : l < r
            case .dailyCostHighest:
                let (l, r) = (dailyCosts[lhs.persistentModelID]!, dailyCosts[rhs.persistentModelID]!)
                return l == r ? isOrderedByName(lhs, rhs) : l > r
            case .newestPurchase:
                return lhs.purchaseDate == rhs.purchaseDate
                    ? isOrderedByName(lhs, rhs) : lhs.purchaseDate > rhs.purchaseDate
            case .priceHighest:
                return lhs.purchasePrice == rhs.purchasePrice
                    ? isOrderedByName(lhs, rhs) : lhs.purchasePrice > rhs.purchasePrice
            case .name:
                return isOrderedByName(lhs, rhs)
            }
        }
    }

    private func matches(_ item: Item, keyword: String) -> Bool {
        item.name.localizedCaseInsensitiveContains(keyword)
            || item.note.localizedCaseInsensitiveContains(keyword)
            || (item.category?.name.localizedCaseInsensitiveContains(keyword) ?? false)
    }

    private func isOrderedByName(_ lhs: Item, _ rhs: Item) -> Bool {
        lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
    }
}
