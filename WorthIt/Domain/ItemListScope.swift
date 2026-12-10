import Foundation
import SwiftData

/// 物品清單的顯示範圍，由側邊欄的選擇決定。
enum ItemListScope: Hashable {
    /// 所有使用中的物品。
    case allActive
    /// 某個分類中使用中的物品。
    case category(Category)
    /// 已退役與已售出的物品。
    case archived

    func includes(_ item: Item) -> Bool {
        switch self {
        case .allActive:
            item.status == .inUse
        case .category(let category):
            item.status == .inUse && item.category?.persistentModelID == category.persistentModelID
        case .archived:
            item.status != .inUse
        }
    }
}
