import Combine
import Foundation

/// 收藏的城市电台：免费版最多 3 个，Pro 不限。
@MainActor
final class FavoritesStore: ObservableObject {
    static let freeLimit = 3

    @Published private(set) var ids: [String] = []

    private let defaultsKey = "globelive.favorites"

    init() {
        ids = UserDefaults.standard.stringArray(forKey: defaultsKey) ?? []
    }

    enum ToggleResult {
        case added
        case removed
        case limitReached
    }

    func isFavorite(_ id: String) -> Bool {
        ids.contains(id)
    }

    func count(forPro isPro: Bool) -> Int { ids.count }

    @discardableResult
    func toggle(_ id: String, isPro: Bool) -> ToggleResult {
        if let index = ids.firstIndex(of: id) {
            ids.remove(at: index)
            save()
            return .removed
        }
        if !isPro && ids.count >= Self.freeLimit {
            return .limitReached
        }
        ids.append(id)
        save()
        return .added
    }

    func remove(_ id: String) {
        ids.removeAll { $0 == id }
        save()
    }

    private func save() {
        UserDefaults.standard.set(ids, forKey: defaultsKey)
    }
}
