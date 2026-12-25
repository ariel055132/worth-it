import SwiftData
import SwiftUI

/// 兩欄式主畫面：側邊欄 → 物品清單（頂部是總金額與日均成本）；點物品才推入詳細資料。
/// 也負責「檔案 → 匯出資料…」：把整個資料庫存成一份 JSON。
struct ContentView: View {
    @Environment(DayClock.self) private var dayClock
    @Environment(\.modelContext) private var modelContext
    @State private var selection: ItemListScope = .allActive
    @State private var path: [Item] = []
    @State private var exportDocument: ExportDocument?
    @State private var exportErrorMessage: String?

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
        .focusedSceneValue(\.exportData, ExportDataAction(perform: startExport))
        .fileExporter(
            isPresented: isExporting,
            document: exportDocument,
            contentType: .json,
            defaultFilename: exportDocument?.defaultFilename
        ) { result in
            if case .failure(let error) = result {
                exportErrorMessage = error.localizedDescription
            }
        }
        .alert("無法匯出資料", isPresented: isShowingExportError, presenting: exportErrorMessage) { _ in
            Button("好") {}
        } message: { message in
            Text(message)
        }
    }

    private var isExporting: Binding<Bool> {
        Binding(get: { exportDocument != nil }, set: { if !$0 { exportDocument = nil } })
    }

    private var isShowingExportError: Binding<Bool> {
        Binding(get: { exportErrorMessage != nil }, set: { if !$0 { exportErrorMessage = nil } })
    }

    private func startExport() {
        let exporter = DataExporter()
        let now = Date.now
        let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
        do {
            let snapshot = try exporter.makeSnapshot(from: modelContext, exportedAt: now, appVersion: appVersion)
            exportDocument = ExportDocument(
                data: try exporter.encode(snapshot),
                defaultFilename: exporter.defaultFilename(exportedAt: now)
            )
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }
}
