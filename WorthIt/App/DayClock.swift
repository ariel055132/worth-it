import AppKit
import Foundation
import Observation

/// 提供「今天」的日期。跨過午夜或 App 回到前景時更新，讓所有日均成本一起重新計算。
@Observable
final class DayClock {
    private(set) var today: Date
    private let calendar: Calendar
    @ObservationIgnored private var observers: [NSObjectProtocol] = []

    init(calendar: Calendar = .current) {
        self.calendar = calendar
        self.today = .now

        let names: [Notification.Name] = [.NSCalendarDayChanged, NSApplication.didBecomeActiveNotification]
        for name in names {
            let observer = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refresh()
                }
            }
            observers.append(observer)
        }
    }

    /// 日期換了才更新，避免同一天內不必要的重繪。
    func refresh() {
        let now = Date.now
        if !calendar.isDate(now, inSameDayAs: today) {
            today = now
        }
    }
}
