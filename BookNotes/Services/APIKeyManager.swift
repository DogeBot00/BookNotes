import Foundation

class APIKeyManager {

    private static let userDefaultsKey = "claude_api_key"
    private static let defaultKey = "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"

    var apiKey: String {
        get {
            let stored = UserDefaults.standard.string(forKey: Self.userDefaultsKey)
            if let stored, !stored.isEmpty {
                return stored
            }
            return Self.defaultKey
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Self.userDefaultsKey)
        }
    }

    var hasCustomKey: Bool {
        guard let stored = UserDefaults.standard.string(forKey: Self.userDefaultsKey) else {
            return false
        }
        return !stored.isEmpty && stored != Self.defaultKey
    }
}
