import SwiftData
import SwiftUI

/// 物品詳情：日均成本、淨成本、累計天數與購買資訊。
struct ItemDetailView: View {
    private let item: Item
    private let calculator = CostCalculator()
    private let asOf: Date

    @State private var isEditing = false
    @State private var errorMessage: String?

    init(item: Item, asOf: Date) {
        self.item = item
        self.asOf = asOf
    }

    var body: some View {
        let netCost = calculator.netCost(of: item)

        Form {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text(item.category?.name ?? "未分類")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(Self.money(calculator.dailyCost(of: item, asOf: asOf)))
                        .font(.system(size: 40, weight: .semibold).monospacedDigit())
                    Text(item.status == .inUse ? "每天的持有成本，會隨使用天數下降" : "已停止累計的日均成本")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("成本") {
                LabeledContent(netCost < 0 ? "淨收益" : "淨成本", value: Self.money(abs(netCost)))
                LabeledContent("累計天數", value: "\(calculator.costDays(for: item, asOf: asOf)) 天")
                LabeledContent("購買價格", value: Self.money(item.purchasePrice))
                if let resalePrice = item.resalePrice {
                    LabeledContent("二手售價", value: Self.money(resalePrice))
                }
            }

            Section("購買資訊") {
                LabeledContent("狀態", value: statusText)
                LabeledContent("購買日期", value: item.purchaseDate.formatted(date: .long, time: .omitted))
                if let costEndDate = item.costEndDate {
                    LabeledContent("成本截止日", value: costEndDate.formatted(date: .long, time: .omitted))
                }
            }

            if !item.note.isEmpty {
                Section("備註") {
                    Text(item.note)
                        .textSelection(.enabled)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(item.name)
        .toolbar {
            ToolbarItem {
                Menu {
                    if item.status == .inUse {
                        Button("今天退役") { markRetiredToday() }
                        Button("標記售出…") { isEditing = true }
                    } else {
                        Button("恢復使用中") { item.markInUse() }
                    }
                } label: {
                    Label("狀態", systemImage: "arrow.triangle.2.circlepath")
                }
                .help("變更狀態")
            }
            ToolbarItem {
                Button {
                    isEditing = true
                } label: {
                    Label("編輯", systemImage: "pencil")
                }
                .keyboardShortcut("e", modifiers: .command)
                .help("編輯物品（⌘E）")
            }
        }
        .sheet(isPresented: $isEditing) {
            ItemFormView(editingItem: item, defaultCategory: nil, asOf: asOf)
        }
        .alert("無法變更狀態", isPresented: isShowingError, presenting: errorMessage) { _ in
            Button("好") {}
        } message: { message in
            Text(message)
        }
    }

    private var statusText: String {
        switch item.status {
        case .inUse: "使用中"
        case .retired: "已退役"
        case .sold: "已售出"
        }
    }

    private var isShowingError: Binding<Bool> {
        Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })
    }

    private func markRetiredToday() {
        do {
            try item.markRetired(on: asOf, today: asOf)
        } catch {
            errorMessage = "退役日期不能早於購買日期。"
        }
    }

    private static func money(_ value: Decimal) -> String {
        value.formatted(.currency(code: Locale.current.currency?.identifier ?? "TWD").precision(.fractionLength(0...2)))
    }
}
