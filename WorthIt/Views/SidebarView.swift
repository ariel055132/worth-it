import SwiftData
import SwiftUI

/// 側邊欄：全部物品、已封存，以及可自訂的分類。
struct SidebarView: View {
    @Binding var selection: ItemListScope
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Environment(\.modelContext) private var modelContext

    @State private var nameEditor: NameEditor?
    @State private var editingName = ""
    @State private var categoryPendingDeletion: Category?
    @State private var errorMessage: String?

    private var store: CategoryStore {
        CategoryStore(context: modelContext)
    }

    var body: some View {
        List(selection: listSelection) {
            Section("物品") {
                Label("全部物品", systemImage: "shippingbox")
                    .tag(ItemListScope.allActive)
                Label("已封存", systemImage: "archivebox")
                    .tag(ItemListScope.archived)
            }

            Section("分類") {
                ForEach(categories) { category in
                    Label(category.name, systemImage: "folder")
                        .badge(category.items.filter { $0.status == .inUse }.count)
                        .tag(ItemListScope.category(category))
                        .contextMenu {
                            Button("重新命名…") {
                                editingName = category.name
                                nameEditor = .rename(category)
                            }
                            Button("刪除…", role: .destructive) {
                                categoryPendingDeletion = category
                            }
                        }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                editingName = ""
                nameEditor = .add
            } label: {
                Label("新增分類", systemImage: "plus")
            }
            .buttonStyle(.borderless)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
        }
        .alert(nameEditor?.title ?? "", isPresented: isEditingName, presenting: nameEditor) { editor in
            TextField("分類名稱", text: $editingName)
            Button("取消", role: .cancel) {}
            Button("儲存") { commit(editor) }
        }
        .confirmationDialog(
            "刪除分類「\(categoryPendingDeletion?.name ?? "")」？",
            isPresented: isConfirmingDeletion,
            presenting: categoryPendingDeletion
        ) { category in
            Button("刪除", role: .destructive) { delete(category) }
        } message: { category in
            Text("裡面的 \(category.items.count) 件物品不會被刪除，會變成未分類。")
        }
        .alert("無法儲存分類", isPresented: isShowingError, presenting: errorMessage) { _ in
            Button("好") {}
        } message: { message in
            Text(message)
        }
    }

    /// `List` 需要可選的選擇值；側邊欄永遠有一個選擇，所以忽略取消選取。
    private var listSelection: Binding<ItemListScope?> {
        Binding(
            get: { selection },
            set: { newValue in
                if let newValue { selection = newValue }
            }
        )
    }

    private var isEditingName: Binding<Bool> {
        Binding(get: { nameEditor != nil }, set: { if !$0 { nameEditor = nil } })
    }

    private var isConfirmingDeletion: Binding<Bool> {
        Binding(get: { categoryPendingDeletion != nil }, set: { if !$0 { categoryPendingDeletion = nil } })
    }

    private var isShowingError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private func commit(_ editor: NameEditor) {
        do {
            switch editor {
            case .add:
                let category = try store.add(name: editingName)
                selection = .category(category)
            case .rename(let category):
                try store.rename(category, to: editingName)
            }
        } catch let error as CategoryValidationError {
            errorMessage = switch error {
            case .emptyName: "分類名稱不能空白。"
            case .duplicateName: "已經有同名的分類了。"
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func delete(_ category: Category) {
        // 先切回有效頁面，再刪除目前選取的分類。
        if selection == .category(category) {
            selection = .allActive
        }
        store.delete(category)
    }

    private enum NameEditor {
        case add
        case rename(Category)

        var title: String {
            switch self {
            case .add: "新增分類"
            case .rename: "重新命名分類"
            }
        }
    }
}
