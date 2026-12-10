import Foundation

/// 物品目前的使用狀態。
enum ItemStatus: String, Codable, CaseIterable {
    /// 使用中：日均成本持續累計到今天。
    case inUse
    /// 已退役：成本累計到退役日為止。
    case retired
    /// 已售出：成本累計到截止日，並扣除二手售價。
    case sold
}
