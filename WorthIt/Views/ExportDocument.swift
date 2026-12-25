import SwiftUI
import UniformTypeIdentifiers

/// 交給 `fileExporter` 寫檔用的匯出內容。資料在按下匯出時就編碼好，編碼失敗能在選擇存檔位置之前就告訴使用者。
struct ExportDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.json]

    let data: Data
    let defaultFilename: String

    init(data: Data, defaultFilename: String) {
        self.data = data
        self.defaultFilename = defaultFilename
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = data
        self.defaultFilename = configuration.file.filename ?? "WorthIt-backup.json"
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

/// 目前視窗的「匯出資料」動作，由 `ContentView` 提供給選單。
struct ExportDataAction {
    let perform: () -> Void

    func callAsFunction() {
        perform()
    }
}

extension FocusedValues {
    /// 沒有視窗在前景時是 nil，選單項目會變成不能按。
    @Entry var exportData: ExportDataAction?
}

/// 檔案選單裡的「匯出資料…」（⇧⌘E）。
struct ExportCommands: Commands {
    @FocusedValue(\.exportData) private var exportData

    var body: some Commands {
        CommandGroup(replacing: .importExport) {
            Button("匯出資料…") {
                exportData?()
            }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(exportData == nil)
        }
    }
}
