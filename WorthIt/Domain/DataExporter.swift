import Foundation
import SwiftData

/// 把所有分類與物品轉成 `ExportSnapshot`，再編碼成 JSON。
struct DataExporter {
    static let formatVersion = 1

    /// 判斷「哪一天」用的曆法與時區，要跟算成本天數的 `CostCalculator` 一致。
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    /// 讀出資料庫裡所有分類與物品。
    func makeSnapshot(from context: ModelContext, exportedAt: Date, appVersion: String) throws -> ExportSnapshot {
        let categories = try context.fetch(FetchDescriptor<Category>())
        let items = try context.fetch(FetchDescriptor<Item>())
        return makeSnapshot(categories: categories, items: items, exportedAt: exportedAt, appVersion: appVersion)
    }

    /// 分類依 `sortOrder` 排列並編上 id，物品依建立時間排列，同一份資料每次匯出的順序都一樣。
    func makeSnapshot(categories: [Category], items: [Item], exportedAt: Date, appVersion: String) -> ExportSnapshot {
        let sortedCategories = categories.sorted { ($0.sortOrder, $0.name) < ($1.sortOrder, $1.name) }
        var categoryIDs: [ObjectIdentifier: String] = [:]
        let categoryRecords = sortedCategories.enumerated().map { index, category in
            let id = "category-\(index + 1)"
            categoryIDs[ObjectIdentifier(category)] = id
            return ExportSnapshot.CategoryRecord(id: id, name: category.name, sortOrder: category.sortOrder)
        }

        let itemRecords = items
            .sorted { ($0.createdAt, $0.name) < ($1.createdAt, $1.name) }
            .map { item in
                ExportSnapshot.ItemRecord(
                    name: item.name,
                    categoryId: item.category.flatMap { categoryIDs[ObjectIdentifier($0)] },
                    purchasePrice: Self.amountString(item.purchasePrice),
                    purchaseDate: dayString(item.purchaseDate),
                    status: item.status.rawValue,
                    costEndDate: item.costEndDate.map(dayString),
                    resalePrice: item.resalePrice.map(Self.amountString),
                    note: item.note,
                    createdAt: Self.timestampString(item.createdAt)
                )
            }

        return ExportSnapshot(
            formatVersion: Self.formatVersion,
            exportedAt: Self.timestampString(exportedAt),
            appVersion: appVersion,
            categories: categoryRecords,
            items: itemRecords
        )
    }

    func encode(_ snapshot: ExportSnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(snapshot)
    }

    /// 預設檔名，例如 `WorthIt-backup-2026-12-25.json`。
    func defaultFilename(exportedAt: Date) -> String {
        "WorthIt-backup-\(dayString(exportedAt)).json"
    }

    /// 依使用者的時區取「哪一天」，但一律用西元年寫出。
    /// 使用者若把系統曆法設成民國曆，月曆上的日子相同，寫進檔案的仍是 `2026-12-25` 而不是 `115-12-25`。
    private func dayString(_ date: Date) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let components = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0)
    }

    /// `Decimal` 的 description 不受地區設定影響，小數點固定是 `.`，也不加千分位。
    private static func amountString(_ amount: Decimal) -> String {
        amount.description
    }

    private static func timestampString(_ date: Date) -> String {
        date.formatted(.iso8601)
    }
}
