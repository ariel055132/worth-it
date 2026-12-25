import Foundation

/// 匯出檔的內容，也就是寫進 JSON 的格式。跟 SwiftData 的 model 分開，資料庫結構改了也不影響已匯出的檔案。
///
/// 格式約定（`formatVersion` 1）：
/// - 金額存成字串（例如 `"35900"`、`"12.5"`），避免經過浮點數失去精度。
/// - 購買日與成本截止日存成 `yyyy-MM-dd`，記的是使用者看到的那一天，換時區也不會差一天。
/// - `exportedAt`、`createdAt` 是 UTC 的 ISO 8601 時間。
/// - 物品用 `categoryId` 對應分類；`id` 只在這個檔案裡有意義。沒有值的欄位不會寫出。
struct ExportSnapshot: Codable, Equatable {
    /// 格式版本。之後改格式要遞增，讀檔的一方依版本號判斷怎麼解讀。
    var formatVersion: Int
    var exportedAt: String
    var appVersion: String
    var categories: [CategoryRecord]
    var items: [ItemRecord]

    struct CategoryRecord: Codable, Equatable {
        var id: String
        var name: String
        var sortOrder: Int
    }

    struct ItemRecord: Codable, Equatable {
        var name: String
        var categoryId: String?
        var purchasePrice: String
        var purchaseDate: String
        var status: String
        var costEndDate: String?
        var resalePrice: String?
        var note: String
        var createdAt: String
    }
}
