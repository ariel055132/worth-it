import Foundation
import SwiftData
import Testing
@testable import WorthIt

@Suite("CategoryStore")
struct CategoryStoreTests {
    let today = day(2026, 12, 20)

    @Test("新增分類，名稱去除空白，排序接在最後")
    func addAppendsSortOrder() throws {
        let context = try makeContext()
        let store = CategoryStore(context: context)

        let first = try store.add(name: "  書籍  ")
        let second = try store.add(name: "文具")

        #expect(first.name == "書籍")
        #expect(second.sortOrder == first.sortOrder + 1)
    }

    @Test("名稱不可空白，也不可重複（不分大小寫）")
    func rejectsInvalidNames() throws {
        let context = try makeContext()
        let store = CategoryStore(context: context)
        _ = try store.add(name: "Games")

        #expect(throws: CategoryValidationError.emptyName) {
            try store.add(name: "   ")
        }
        #expect(throws: CategoryValidationError.duplicateName) {
            try store.add(name: "games")
        }
    }

    @Test("改名可以保留自己的名稱，但不可與其他分類相同")
    func rename() throws {
        let context = try makeContext()
        let store = CategoryStore(context: context)
        let books = try store.add(name: "書籍")
        _ = try store.add(name: "文具")

        try store.rename(books, to: "書籍")
        try store.rename(books, to: "雜誌")
        #expect(books.name == "雜誌")

        #expect(throws: CategoryValidationError.duplicateName) {
            try store.rename(books, to: "文具")
        }
        #expect(books.name == "雜誌")
    }

    @Test("刪除分類後，物品保留並變成未分類")
    func deleteKeepsItems() throws {
        let context = try makeContext()
        let store = CategoryStore(context: context)
        let books = try store.add(name: "書籍")
        let novel = try insertItem("小說", price: 300, purchased: today, category: books, in: context, today: today)
        try context.save()

        store.delete(books)
        try context.save()

        #expect(novel.category == nil)
        #expect(try context.fetchCount(FetchDescriptor<WorthIt.Category>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<Item>()) == 1)
    }
}

@Suite("DefaultCategorySeeder")
struct DefaultCategorySeederTests {
    func makeDefaults() -> UserDefaults {
        let suiteName = "WorthItTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    @Test("第一次開啟時建立預設分類")
    func seedsOnFirstLaunch() throws {
        let context = try makeContext()
        DefaultCategorySeeder.seedIfNeeded(context: context, defaults: makeDefaults())

        let categories = try context.fetch(FetchDescriptor<WorthIt.Category>(sortBy: [SortDescriptor(\.sortOrder)]))
        #expect(categories.first?.name == "3C 電子")
        #expect(categories.last?.name == "其他")
        #expect(categories.map(\.sortOrder) == Array(0..<categories.count))
    }

    @Test("只建立一次，使用者刪光分類後不會被補回")
    func seedsOnlyOnce() throws {
        let context = try makeContext()
        let defaults = makeDefaults()
        DefaultCategorySeeder.seedIfNeeded(context: context, defaults: defaults)
        try context.delete(model: WorthIt.Category.self)
        try context.save()

        DefaultCategorySeeder.seedIfNeeded(context: context, defaults: defaults)

        #expect(try context.fetchCount(FetchDescriptor<WorthIt.Category>()) == 0)
    }

    @Test("已經有分類時不會再加入預設分類")
    func skipsWhenCategoriesExist() throws {
        let context = try makeContext()
        context.insert(WorthIt.Category(name: "自己的分類", sortOrder: 0))
        try context.save()

        DefaultCategorySeeder.seedIfNeeded(context: context, defaults: makeDefaults())

        #expect(try context.fetchCount(FetchDescriptor<WorthIt.Category>()) == 1)
    }
}
