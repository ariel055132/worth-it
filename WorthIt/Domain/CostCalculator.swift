import Foundation

/// 計算物品的日均成本。
///
/// - 累計天數 = 購買日到截止日的日曆日差 + 1（購買當天算 1 天）
///   截止日：使用中取 `asOf`；退役或售出取 `costEndDate`。
/// - 淨成本 = 購買價 −（售出時的二手售價，否則為 0），可能為負（淨收益）。
/// - 日均成本 = 淨成本 ÷ 累計天數
struct CostCalculator {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func costDays(for item: Item, asOf: Date) -> Int {
        let endDate = item.status == .inUse ? asOf : (item.costEndDate ?? asOf)
        let start = calendar.startOfDay(for: item.purchaseDate)
        let end = calendar.startOfDay(for: endDate)
        let difference = calendar.dateComponents([.day], from: start, to: end).day ?? 0
        return max(1, difference + 1)
    }

    func netCost(of item: Item) -> Decimal {
        guard item.status == .sold, let resalePrice = item.resalePrice else {
            return item.purchasePrice
        }
        return item.purchasePrice - resalePrice
    }

    func dailyCost(of item: Item, asOf: Date) -> Decimal {
        netCost(of: item) / Decimal(costDays(for: item, asOf: asOf))
    }
}
