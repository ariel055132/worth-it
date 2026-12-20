import Foundation
import SwiftData
@testable import WorthIt

/// 以目前時區的正午建立日期，避免跨時區時被算成前一天或後一天。
func day(_ year: Int, _ month: Int, _ day: Int) -> Date {
    Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12))!
}

/// 建立只存在記憶體中的資料庫，每個測試各自獨立。
func makeContext() throws -> ModelContext {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try ModelContainer(for: Item.self, Category.self, configurations: configuration)
    return ModelContext(container)
}

/// 建立一件使用中的物品並加入資料庫。
@discardableResult
func insertItem(
    _ name: String,
    price: Decimal,
    purchased: Date,
    note: String = "",
    category: WorthIt.Category? = nil,
    in context: ModelContext,
    today: Date
) throws -> Item {
    let item = try Item(
        name: name, purchasePrice: price, purchaseDate: purchased,
        note: note, category: category, today: today
    )
    context.insert(item)
    return item
}
