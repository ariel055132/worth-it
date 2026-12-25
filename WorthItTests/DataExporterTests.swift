import Foundation
import SwiftData
import Testing
@testable import WorthIt

@Suite("DataExporter：匯出資料")
struct DataExporterTests {
    let today = day(2026, 12, 20)
    let exportedAt = day(2026, 12, 25)

    func calendar(_ timeZoneID: String, identifier: Calendar.Identifier = .gregorian) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = TimeZone(identifier: timeZoneID)!
        return calendar
    }

    func exportedDate(_ string: String) throws -> Date {
        try Date(string, strategy: .iso8601)
    }

    @Test("分類依排序編號，物品用 categoryId 對應；未分類的物品沒有 categoryId")
    func mapsCategories() throws {
        let context = try makeContext()
        let clothing = WorthIt.Category(name: "服飾配件", sortOrder: 1)
        let tech = WorthIt.Category(name: "3C 電子", sortOrder: 0)
        context.insert(clothing)
        context.insert(tech)
        try insertItem("筆電", price: 30000, purchased: day(2026, 12, 1), category: tech, in: context, today: today)
        try insertItem("外套", price: 4000, purchased: day(2026, 12, 1), category: clothing, in: context, today: today)
        try insertItem("雨傘", price: 300, purchased: day(2026, 12, 1), in: context, today: today)
        try context.save()

        let snapshot = try DataExporter().makeSnapshot(from: context, exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(snapshot.categories == [
            .init(id: "category-1", name: "3C 電子", sortOrder: 0),
            .init(id: "category-2", name: "服飾配件", sortOrder: 1),
        ])
        let categoryByItem = Dictionary(uniqueKeysWithValues: snapshot.items.map { ($0.name, $0.categoryId) })
        #expect(categoryByItem["筆電"] == "category-1")
        #expect(categoryByItem["外套"] == "category-2")
        #expect(categoryByItem["雨傘"] == .some(nil))
    }

    @Test("沒有物品的分類也會匯出")
    func exportsEmptyCategories() throws {
        let context = try makeContext()
        context.insert(WorthIt.Category(name: "書籍", sortOrder: 0))
        try context.save()

        let snapshot = try DataExporter().makeSnapshot(from: context, exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(snapshot.categories.map(\.name) == ["書籍"])
        #expect(snapshot.items.isEmpty)
    }

    @Test("三種狀態各自寫出對應的截止日與二手售價")
    func exportsStatusFields() throws {
        let context = try makeContext()
        let calendar = Calendar.current
        let inUse = try insertItem("耳機", price: 2000, purchased: day(2026, 12, 1), note: "降噪", in: context, today: today)
        let retired = try insertItem("舊滑鼠", price: 800, purchased: day(2026, 11, 1), in: context, today: today)
        try retired.markRetired(on: day(2026, 12, 10), today: today)
        let sold = try insertItem("舊手機", price: 10000, purchased: day(2026, 10, 1), in: context, today: today)
        try sold.markSold(on: day(2026, 12, 15), resalePrice: Decimal(string: "6000.5")!, today: today)
        try context.save()

        let snapshot = DataExporter(calendar: calendar)
            .makeSnapshot(categories: [], items: [inUse, retired, sold], exportedAt: exportedAt, appVersion: "0.1.0")
        let records = Dictionary(uniqueKeysWithValues: snapshot.items.map { ($0.name, $0) })

        let inUseRecord = try #require(records["耳機"])
        #expect(inUseRecord.status == "inUse")
        #expect(inUseRecord.purchaseDate == "2026-12-01")
        #expect(inUseRecord.costEndDate == nil)
        #expect(inUseRecord.resalePrice == nil)
        #expect(inUseRecord.note == "降噪")

        let retiredRecord = try #require(records["舊滑鼠"])
        #expect(retiredRecord.status == "retired")
        #expect(retiredRecord.costEndDate == "2026-12-10")
        #expect(retiredRecord.resalePrice == nil)

        let soldRecord = try #require(records["舊手機"])
        #expect(soldRecord.status == "sold")
        #expect(soldRecord.costEndDate == "2026-12-15")
        #expect(soldRecord.resalePrice == "6000.5")
    }

    @Test("金額存成字串，小數不失真")
    func amountsKeepPrecision() throws {
        let context = try makeContext()
        let price = Decimal(string: "12345678.91")!
        let item = try insertItem("相機", price: price, purchased: day(2026, 12, 1), in: context, today: today)

        let snapshot = DataExporter().makeSnapshot(categories: [], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(snapshot.items.first?.purchasePrice == "12345678.91")
        #expect(Decimal(string: snapshot.items.first?.purchasePrice ?? "") == price)
    }

    @Test("日期依使用者時區取當天：台北凌晨 1 點購買，記的是台北那一天")
    func dayUsesCalendarTimeZone() throws {
        let context = try makeContext()
        let taipei = calendar("Asia/Taipei")
        // 台北 2026-03-14 01:00，等於 UTC 2026-03-13 17:00。
        let purchased = taipei.date(from: DateComponents(year: 2026, month: 3, day: 14, hour: 1))!
        let item = try insertItem("檯燈", price: 900, purchased: purchased, in: context, today: today)

        let inTaipei = DataExporter(calendar: taipei)
            .makeSnapshot(categories: [], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")
        let inUTC = DataExporter(calendar: calendar("UTC"))
            .makeSnapshot(categories: [], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(inTaipei.items.first?.purchaseDate == "2026-03-14")
        #expect(inUTC.items.first?.purchaseDate == "2026-03-13")
    }

    @Test("系統用民國曆時，日期仍寫成西元年")
    func dayUsesGregorianYear() throws {
        let context = try makeContext()
        let republicOfChina = calendar("Asia/Taipei", identifier: .republicOfChina)
        let purchased = republicOfChina.date(from: DateComponents(year: 115, month: 12, day: 1, hour: 12))!
        let item = try insertItem("書桌", price: 5000, purchased: purchased, in: context, today: today)

        let snapshot = DataExporter(calendar: republicOfChina)
            .makeSnapshot(categories: [], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(snapshot.items.first?.purchaseDate == "2026-12-01")
    }

    @Test("匯出時間與建立時間存成可以解析回來的 ISO 8601")
    func timestampsAreISO8601() throws {
        let context = try makeContext()
        let item = try insertItem("水壺", price: 600, purchased: day(2026, 12, 1), in: context, today: today)

        let snapshot = DataExporter().makeSnapshot(categories: [], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")

        #expect(try exportedDate(snapshot.exportedAt) == exportedAt)
        let createdAt = try exportedDate(try #require(snapshot.items.first?.createdAt))
        // ISO 8601 只到秒，所以允許不到一秒的誤差。
        #expect(abs(createdAt.timeIntervalSince(item.createdAt)) < 1)
    }

    @Test("物品依建立時間排列，同一份資料每次匯出的結果相同")
    func outputIsStable() throws {
        let context = try makeContext()
        let tech = WorthIt.Category(name: "3C 電子", sortOrder: 0)
        context.insert(tech)
        let first = try insertItem("筆電", price: 30000, purchased: day(2026, 12, 1), category: tech, in: context, today: today)
        let second = try insertItem("耳機", price: 2000, purchased: day(2026, 12, 2), category: tech, in: context, today: today)
        let exporter = DataExporter()

        let forward = try exporter.encode(
            exporter.makeSnapshot(categories: [tech], items: [first, second], exportedAt: exportedAt, appVersion: "0.1.0")
        )
        let reversed = try exporter.encode(
            exporter.makeSnapshot(categories: [tech], items: [second, first], exportedAt: exportedAt, appVersion: "0.1.0")
        )

        #expect(forward == reversed)
    }

    @Test("JSON 帶格式版本，金額是字串，沒有值的欄位不寫出，而且能解碼回同樣的內容")
    func encodesJSON() throws {
        let context = try makeContext()
        let tech = WorthIt.Category(name: "3C 電子", sortOrder: 0)
        context.insert(tech)
        let item = try insertItem("筆電", price: 30000, purchased: day(2026, 12, 1), category: tech, in: context, today: today)
        let exporter = DataExporter()
        let snapshot = exporter.makeSnapshot(categories: [tech], items: [item], exportedAt: exportedAt, appVersion: "0.1.0")

        let data = try exporter.encode(snapshot)

        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["formatVersion"] as? Int == 1)
        #expect(json["appVersion"] as? String == "0.1.0")
        let itemJSON = try #require((json["items"] as? [[String: Any]])?.first)
        #expect(itemJSON["purchasePrice"] as? String == "30000")
        #expect(itemJSON["categoryId"] as? String == "category-1")
        #expect(itemJSON["costEndDate"] == nil)
        #expect(itemJSON["resalePrice"] == nil)
        #expect(try JSONDecoder().decode(ExportSnapshot.self, from: data) == snapshot)
    }

    @Test("預設檔名帶匯出當天的日期")
    func defaultFilename() {
        let taipei = calendar("Asia/Taipei")
        let exportedAt = taipei.date(from: DateComponents(year: 2026, month: 12, day: 25, hour: 9))!

        #expect(DataExporter(calendar: taipei).defaultFilename(exportedAt: exportedAt) == "WorthIt-backup-2026-12-25.json")
    }
}
