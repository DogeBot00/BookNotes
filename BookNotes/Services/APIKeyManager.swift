import Foundation

class APIKeyManager {

    private static let userDefaultsKey = "claude_api_key"
    var apiKey: String {
        get {
            let stored = UserDefaults.standard.string(forKey: Self.userDefaultsKey)
            if let stored, !stored.isEmpty {
                return stored
            }
            return ""
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.userDefaultsKey)
        }
    }

    var hasCustomKey: Bool {
        guard let stored = UserDefaults.standard.string(forKey: Self.userDefaultsKey) else {
            return false
        }
        return !stored.isEmpty
    }
}
