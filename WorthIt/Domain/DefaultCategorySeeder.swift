import Foundation
import SwiftData

/// 第一次打開 App 時建立預設分類。只執行一次：使用者之後把分類刪光，也不會再被補回。
struct DefaultCategorySeeder {
    private static let didSeedKey = "didSeedDefaultCategories"
    private static let defaultNames = ["3C 電子", "服飾配件", "家具家電", "廚房用品", "運動休閒", "其他"]

    private init() {}

    static func seedIfNeeded(context: ModelContext, defaults: UserDefaults) {
        guard !defaults.bool(forKey: didSeedKey) else { return }

        let existingCount = (try? context.fetchCount(FetchDescriptor<Category>())) ?? 0
        if existingCount == 0 {
            for (index, name) in defaultNames.enumerated() {
                context.insert(Category(name: name, sortOrder: index))
            }
            try? context.save()
        }
        defaults.set(true, forKey: didSeedKey)
    }
}
