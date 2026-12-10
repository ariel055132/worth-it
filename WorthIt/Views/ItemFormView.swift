import SwiftData
import SwiftUI

/// 新增或編輯物品的表單。編輯內容先存在 `ItemDraft`，按儲存才寫回物品。
struct ItemFormView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Category.sortOrder) private var categories: [Category]

    @State private var draft: ItemDraft
    @State private var hasAttemptedSave = false
    @State private var saveErrorMessage: String?
    private let editingItem: Item?
    private let asOf: Date

    init(editingItem: Item?, defaultCategory: Category?, asOf: Date) {
        var draft = ItemDraft(item: editingItem, today: asOf)
        if editingItem == nil {
            draft.category = defaultCategory
        }
        self._draft = State(initialValue: draft)
        self.editingItem = editingItem
        self.asOf = asOf
    }

    var body: some View {
        let errors = hasAttemptedSave ? draft.validationErrors(today: asOf) : []

        NavigationStack {
            Form {
                Section("基本資料") {
                    // grouped 表單的輸入框預設無外框且文字靠右，打在結尾的空格看不出來；
                    // 改用有外框、文字靠左的輸入框，游標位置一目了然。
                    TextField("名稱", text: $draft.name, prompt: Text("例如：MacBook Air"))
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.leading)
                    Picker("分類", selection: $draft.category) {
                        Text("未分類").tag(Category?.none)
                        ForEach(categories) { category in
                            Text(category.name).tag(Category?.some(category))
                        }
                    }
                    TextField("購買價格", value: $draft.purchasePrice, format: .number)
                        .textFieldStyle(.roundedBorder)
                        .multilineTextAlignment(.leading)
                    DatePicker("購買日期", selection: $draft.purchaseDate, in: ...latestSelectableDate,
                               displayedComponents: .date)
                }

                Section("狀態") {
                    Picker("狀態", selection: $draft.status) {
                        Text("使用中").tag(ItemStatus.inUse)
                        Text("已退役").tag(ItemStatus.retired)
                        Text("已售出").tag(ItemStatus.sold)
                    }
                    .pickerStyle(.segmented)

                    if draft.status != .inUse {
                        DatePicker(draft.status == .sold ? "成本截止日" : "退役日期",
                                   selection: $draft.costEndDate, in: ...latestSelectableDate,
                                   displayedComponents: .date)
                    }
                    if draft.status == .sold {
                        TextField("二手售價", value: $draft.resalePrice, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.leading)
                        Text("先退役、後售出時，成本截止日請保留退役那天，閒置期間不計入日均。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("備註") {
                    // 用 TextEditor：文字從左邊開始、沒有 placeholder，按 Return 可以直接換行。
                    TextEditor(text: $draft.note)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 72)
                        .accessibilityLabel("備註")
                }

                if !errors.isEmpty {
                    Section {
                        ForEach(errors, id: \.self) { error in
                            Label(Self.message(for: error), systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(editingItem == nil ? "新增物品" : "編輯物品")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("儲存") { save() }
                }
            }
            .alert("無法儲存", isPresented: isShowingSaveError, presenting: saveErrorMessage) { _ in
                Button("好") {}
            } message: { message in
                Text(message)
            }
        }
        .frame(minWidth: 440, minHeight: 500)
    }

    func save() {
        hasAttemptedSave = true
        guard draft.validationErrors(today: asOf).isEmpty else { return }

        do {
            if let editingItem {
                try draft.apply(to: editingItem, today: asOf)
            } else {
                let item = try draft.makeItem(today: asOf)
                modelContext.insert(item)
            }
            dismiss()
        } catch let error as ItemValidationError {
            saveErrorMessage = Self.message(for: error)
        } catch {
            saveErrorMessage = error.localizedDescription
        }
    }

    /// 今天的最後一刻，讓日期選擇器可以選今天、不能選未來。
    private var latestSelectableDate: Date {
        let calendar = Calendar.current
        let startOfTomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: asOf)) ?? asOf
        return startOfTomorrow.addingTimeInterval(-1)
    }

    private var isShowingSaveError: Binding<Bool> {
        Binding(get: { saveErrorMessage != nil }, set: { if !$0 { saveErrorMessage = nil } })
    }

    private static func message(for error: ItemValidationError) -> String {
        switch error {
        case .emptyName: "名稱不能空白。"
        case .negativePurchasePrice: "購買價格不能小於 0。"
        case .futurePurchaseDate: "購買日期不能是未來的日期。"
        case .missingCostEndDate: "請填寫退役或售出的日期。"
        case .futureCostEndDate: "退役或售出日期不能是未來的日期。"
        case .costEndBeforePurchase: "退役或售出日期不能早於購買日期。"
        case .missingResalePrice: "請填寫二手售價（沒賣到錢可填 0）。"
        case .negativeResalePrice: "二手售價不能小於 0。"
        }
    }
}
