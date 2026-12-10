import Foundation
import SwiftData

/// 使用者可自訂的物品分類。刪除分類時，物品保留並變成未分類。
@Model
final class Category {
    var name: String
    var sortOrder: Int

    @Relationship(deleteRule: .nullify, inverse: \Item.category)
    var items: [Item] = []

    init(name: String, sortOrder: Int) {
        self.name = name
        self.sortOrder = sortOrder
    }
}
