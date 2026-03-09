import XCTest
@testable import BookNotes

final class APIKeyManagerTests: XCTestCase {

    private let userDefaultsKey = "claude_api_key"
    var manager: APIKeyManager!

    override func setUp() {
        super.setUp()
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        manager = APIKeyManager()
    }

    override func tearDown() {
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        manager = nil
        super.tearDown()
    }

    // MARK: - Default Key Behavior

    func testApiKeyReturnsDefaultWhenNoCustomKeySet() {
        let key = manager.apiKey
        XCTAssertFalse(key.isEmpty, "Default key should not be empty")
        XCTAssertTrue(key.hasPrefix("sk-ant-"), "Default key should start with sk-ant-")
    }

    func testHasCustomKeyReturnsFalseByDefault() {
        XCTAssertFalse(manager.hasCustomKey)
    }

    // MARK: - Save and Retrieve Custom Key

    func testSavingCustomKeyUpdatesApiKey() {
        let customKey = "sk-ant-custom-test-key-12345"
        manager.apiKey = customKey

        XCTAssertEqual(manager.apiKey, customKey)
    }

    func testHasCustomKeyReturnsTrueAfterSettingCustomKey() {
        manager.apiKey = "sk-ant-my-custom-key"

        XCTAssertTrue(manager.hasCustomKey)
    }

    func testSettingEmptyKeyFallsBackToDefault() {
        manager.apiKey = "sk-ant-temporary"
        manager.apiKey = ""

        // apiKey getter returns default when stored is empty
        XCTAssertTrue(manager.apiKey.hasPrefix("sk-ant-"))
        XCTAssertFalse(manager.hasCustomKey)
    }

    func testCustomKeyPersistsAcrossInstances() {
        let customKey = "sk-ant-persistent-key"
        manager.apiKey = customKey

        let anotherManager = APIKeyManager()
        XCTAssertEqual(anotherManager.apiKey, customKey)
        XCTAssertTrue(anotherManager.hasCustomKey)
    }

    func testHasCustomKeyReturnsFalseWhenStoredEqualsDefault() {
        // Setting the key to the same value as the default should report no custom key
        let defaultKey = manager.apiKey // Get the default
        manager.apiKey = defaultKey

        XCTAssertFalse(manager.hasCustomKey)
    }
}
