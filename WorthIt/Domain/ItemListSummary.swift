import Foundation

/// 清單頁頂部的統計數字：目前範圍內（不受搜尋影響）物品的購入總額與日均成本合計。
struct ItemListSummary {
    let totalPurchaseCost: Decimal
    let totalDailyCost: Decimal
    let itemCount: Int

    static func make(
        items: [Item],
        scope: ItemListScope,
        calculator: CostCalculator,
        asOf: Date
    ) -> ItemListSummary {
        let scoped = items.filter(scope.includes)
        return ItemListSummary(
            totalPurchaseCost: scoped.reduce(Decimal.zero) { $0 + $1.purchasePrice },
            totalDailyCost: scoped.reduce(Decimal.zero) { $0 + calculator.dailyCost(of: $1, asOf: asOf) },
            itemCount: scoped.count
        )
    }
}
