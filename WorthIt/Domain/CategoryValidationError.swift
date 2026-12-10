import Foundation

/// 分類名稱不符合規則時的原因。
enum CategoryValidationError: Error, Equatable {
    case emptyName
    case duplicateName
}
