import SwiftData
import SwiftUI

/// 兩欄式主畫面：側邊欄 → 物品清單（頂部是總金額與日均成本）；點物品才推入詳細資料。
struct ContentView: View {
    @Environment(DayClock.self) private var dayClock
    @State private var selection: ItemListScope = .allActive
    @State private var path: [Item] = []

    var body: some View {
        NavigationSplitView {
            SidebarView(selection: $selection)
                .navigationSplitViewColumnWidth(min: 180, ideal: 220, max: 300)
        } detail: {
            NavigationStack(path: $path) {
                ItemListView(scope: selection, asOf: dayClock.today)
                    .navigationDestination(for: Item.self) { item in
                        ItemDetailView(item: item, asOf: dayClock.today)
                    }
            }
        }
        .onChange(of: selection) {
            // 換側邊欄頁面時回到清單，不停留在上一頁的物品詳情。
            path.removeAll()
        }
        .frame(minWidth: 720, minHeight: 560)
    }
}
