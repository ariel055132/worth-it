import SwiftData
import SwiftUI

@main
struct WorthItApp: App {
    @State private var dayClock = DayClock()
    private let container: ModelContainer

    init() {
        // 跑單元測試時使用記憶體資料庫，不動到真實資料。
        let isRunningTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let configuration = ModelConfiguration(isStoredInMemoryOnly: isRunningTests)
        do {
            container = try ModelContainer(for: Item.self, Category.self, configurations: configuration)
        } catch {
            fatalError("無法建立資料庫：\(error)")
        }
        if !isRunningTests {
            DefaultCategorySeeder.seedIfNeeded(context: container.mainContext, defaults: .standard)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(dayClock)
        }
        .modelContainer(container)
        .commands {
            // ⌘N 留給「新增物品」。
            CommandGroup(replacing: .newItem) {}
            ExportCommands()
        }
    }
}
