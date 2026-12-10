import SwiftData
import SwiftUI

/// 物品清單：頂部顯示目前範圍的購入總額與日均成本合計，底下列出每件物品的日均成本。
/// 點物品才會推入詳細資料頁。
struct ItemListView: View {
    let scope: ItemListScope

    @State private var query = ItemListQuery()
    @State private var isAddingItem = false
    @Query private var items: [Item]
    @Environment(\.modelContext) private var modelContext
    private let calculator = CostCalculator()
    private let asOf: Date

    init(scope: ItemListScope, asOf: Date) {
        self.scope = scope
        self.asOf = asOf
    }

    var body: some View {
        let visibleItems = query.apply(to: items, scope: scope, calculator: calculator, asOf: asOf)
        let summary = ItemListSummary.make(items: items, scope: scope, calculator: calculator, asOf: asOf)

        List {
            summaryHeader(summary)
                .listRowSeparator(.hidden)

            Section {
                ForEach(visibleItems) { item in
                    NavigationLink(value: item) {
                        row(for: item)
                    }
                    .contextMenu {
                        Button("刪除", role: .destructive) { delete(item) }
                    }
                }
            } header: {
                Text("\(visibleItems.count) 件物品")
            }
        }
        .overlay {
            if visibleItems.isEmpty {
                emptyState
                    .padding(.top, 140)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            controlBar
        }
        .navigationTitle(title)
        .sheet(isPresented: $isAddingItem) {
            ItemFormView(editingItem: nil, defaultCategory: defaultCategory, asOf: asOf)
        }
    }

    /// 清單頂部的兩個大數字：購入總額、日均成本合計。
    private func summaryHeader(_ summary: ItemListSummary) -> some View {
        HStack(spacing: 12) {
            statTile("總金額", value: Self.money(summary.totalPurchaseCost),
                     caption: "\(summary.itemCount) 件\(scopeNoun)的購入總額")
            statTile("日均成本", value: Self.money(summary.totalDailyCost),
                     caption: scope == .archived ? "停止累計時的日均合計" : "每天持有這些物品的成本")
        }
        .padding(.vertical, 8)
    }

    private func statTile(_ title: String, value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title.weight(.semibold).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(caption)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }

    private var scopeNoun: String {
        scope == .archived ? "封存物品" : "使用中物品"
    }

    /// 搜尋、排序與新增放在清單欄位內，不放在視窗工具列，拖動欄位分隔線時不會被其他欄的按鈕蓋住。
    private var controlBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("搜尋名稱、分類或備註", text: $query.searchText)
                        .textFieldStyle(.plain)
                    if !query.searchText.isEmpty {
                        Button {
                            query.searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("清除搜尋")
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 7))

                Menu {
                    Picker("排序", selection: $query.sortOrder) {
                        ForEach(ItemSortOrder.allCases, id: \.self) { order in
                            Text(Self.label(for: order)).tag(order)
                        }
                    }
                    .pickerStyle(.inline)
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("排序：\(Self.label(for: query.sortOrder))")

                Button {
                    isAddingItem = true
                } label: {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)
                .keyboardShortcut("n", modifiers: .command)
                .help("新增物品（⌘N）")
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)

            Divider()
        }
        .background(.bar)
    }

    /// 每列兩行：名稱／日均成本、購買價／使用天數。
    /// 用 Grid 讓左右兩邊同一行對齊，右側的標籤、數字、單位各自成欄，數字靠右對齊。
    private func row(for item: Item) -> some View {
        Grid(alignment: .leading, horizontalSpacing: 6, verticalSpacing: 2) {
            GridRow(alignment: .firstTextBaseline) {
                Text(item.name)
                    .font(.headline)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("日均")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Self.money(calculator.dailyCost(of: item, asOf: asOf)))
                    .font(.body.monospacedDigit())
                    .gridColumnAlignment(.trailing)
                Text("/ 天")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            GridRow(alignment: .firstTextBaseline) {
                Text(subtitle(for: item))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                // 購買當天算第 1 天；退役或售出的物品停在成本截止日。
                Text(item.status == .inUse ? "已用" : "共用")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(calculator.costDays(for: item, asOf: asOf).formatted())
                    .font(.body.monospacedDigit())
                    .foregroundStyle(.secondary)
                Text("天")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func subtitle(for item: Item) -> String {
        var parts = [Self.money(item.purchasePrice)]
        switch item.status {
        case .inUse: break
        case .retired: parts.append("已退役")
        case .sold: parts.append("已售出")
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var emptyState: some View {
        if !query.searchText.isEmpty {
            ContentUnavailableView.search(text: query.searchText)
        } else if scope == .archived {
            ContentUnavailableView("沒有封存的物品", systemImage: "archivebox",
                                   description: Text("退役或售出的物品會出現在這裡。"))
        } else {
            ContentUnavailableView("還沒有物品", systemImage: "shippingbox",
                                   description: Text("按 ⌘N 新增第一件物品。"))
        }
    }

    private var title: String {
        switch scope {
        case .allActive: "全部物品"
        case .category(let category): category.name
        case .archived: "已封存"
        }
    }

    private var defaultCategory: Category? {
        if case .category(let category) = scope { category } else { nil }
    }

    private func delete(_ item: Item) {
        modelContext.delete(item)
    }

    private static func label(for order: ItemSortOrder) -> String {
        switch order {
        case .dailyCostLowest: "日均成本：低到高"
        case .dailyCostHighest: "日均成本：高到低"
        case .newestPurchase: "購買日：新到舊"
        case .priceHighest: "購買價：高到低"
        case .name: "名稱"
        }
    }

    private static func money(_ value: Decimal) -> String {
        value.formatted(.currency(code: Locale.current.currency?.identifier ?? "TWD").precision(.fractionLength(0...2)))
    }
}
