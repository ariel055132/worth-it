import Foundation
import SwiftData

/// 分類的新增、改名與刪除。名稱會去除前後空白，不可空白，也不可與其他分類重複（不分大小寫）。
struct CategoryStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func add(name: String) throws -> Category {
        let validName = try validatedName(name, excluding: nil)
        let existing = try context.fetch(FetchDescriptor<Category>())
        let nextSortOrder = (existing.map(\.sortOrder).max() ?? -1) + 1
        let category = Category(name: validName, sortOrder: nextSortOrder)
        context.insert(category)
        return category
    }

    func rename(_ category: Category, to name: String) throws {
        category.name = try validatedName(name, excluding: category)
    }

    /// 刪除分類，裡面的物品保留並變成未分類。
    func delete(_ category: Category) {
        for item in category.items {
            item.category = nil
        }
        context.delete(category)
    }

    private func validatedName(_ name: String, excluding category: Category?) throws -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw CategoryValidationError.emptyName
        }
        let others = try context.fetch(FetchDescriptor<Category>())
            .filter { $0.persistentModelID != category?.persistentModelID }
        if others.contains(where: { $0.name.compare(trimmed, options: .caseInsensitive) == .orderedSame }) {
            throw CategoryValidationError.duplicateName
        }
        return trimmed
    }
}
