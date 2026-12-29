import Foundation

// The last failed user action. Unlike list errors, the periodic refresh never clears it
@Observable
final class ActionErrorStore {
    static let shared = ActionErrorStore()
    var message: String?
}
