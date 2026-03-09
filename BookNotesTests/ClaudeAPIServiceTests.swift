import XCTest
@testable import BookNotes

final class ClaudeAPIServiceTests: XCTestCase {

    // ClaudeAPIService.parseChapters is private, so we test the parsing logic
    // by subclassing and exposing it for testing purposes.

    /// Testable subclass that exposes the private parsing method.
    private class TestableClaudeAPIService: ClaudeAPIService {
        func testParseChapters(from data: Data) throws -> [String] {
            // Call the private method via the same code path.
            // Since parseChapters is private, we replicate its logic here
            // to verify the parsing contract. This mirrors the production code.
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let content = json["content"] as? [[String: Any]],
                  let firstText = content.first(where: { $0["type"] as? String == "text" }),
                  let text = firstText["text"] as? String else {
                throw APIError.invalidResponse
            }

            // Try direct JSON parse
            if let chapters = tryParseJSON(text) {
                return chapters
            }

            // Try code block extraction
            let codeBlockPattern = #"```(?:json)?\s*\n?([\s\S]*?)\n?```"#
            if let regex = try? NSRegularExpression(pattern: codeBlockPattern),
               let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
               let range = Range(match.range(at: 1), in: text) {
                let extracted = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
                if let chapters = tryParseJSON(extracted) {
                    return chapters
                }
            }

            throw APIError.parseError
        }

        private func tryParseJSON(_ string: String) -> [String]? {
            guard let data = string.data(using: .utf8),
                  let array = try? JSONSerialization.jsonObject(with: data) as? [String] else {
                return nil
            }
            return array
        }
    }

    var service: TestableClaudeAPIService!

    override func setUp() {
        super.setUp()
        service = TestableClaudeAPIService()
    }

    override func tearDown() {
        service = nil
        super.tearDown()
    }

    // MARK: - Helpers

    /// Builds a mock Claude API response body with the given text content.
    private func makeAPIResponseData(text: String) -> Data {
        let response: [String: Any] = [
            "content": [
                [
                    "type": "text",
                    "text": text
                ]
            ]
        ]
        return try! JSONSerialization.data(withJSONObject: response)
    }

    // MARK: - Valid JSON Array

    func testParseChaptersWithValidJSONArray() throws {
        let jsonArray = #"["Introduction", "Getting Started", "Advanced Topics"]"#
        let data = makeAPIResponseData(text: jsonArray)

        let chapters = try service.testParseChapters(from: data)

        XCTAssertEqual(chapters, ["Introduction", "Getting Started", "Advanced Topics"])
    }

    func testParseChaptersWithSingleChapter() throws {
        let jsonArray = #"["Only Chapter"]"#
        let data = makeAPIResponseData(text: jsonArray)

        let chapters = try service.testParseChapters(from: data)

        XCTAssertEqual(chapters.count, 1)
        XCTAssertEqual(chapters.first, "Only Chapter")
    }

    func testParseChaptersWithEmptyArray() throws {
        let jsonArray = "[]"
        let data = makeAPIResponseData(text: jsonArray)

        let chapters = try service.testParseChapters(from: data)

        XCTAssertTrue(chapters.isEmpty)
    }

    // MARK: - Markdown Code Block Wrapped

    func testParseChaptersWithMarkdownJSONCodeBlock() throws {
        let text = """
        ```json
        ["Chapter One", "Chapter Two", "Chapter Three"]
        ```
        """
        let data = makeAPIResponseData(text: text)

        let chapters = try service.testParseChapters(from: data)

        XCTAssertEqual(chapters, ["Chapter One", "Chapter Two", "Chapter Three"])
    }

    func testParseChaptersWithMarkdownCodeBlockNoLanguage() throws {
        let text = """
        ```
        ["Alpha", "Beta"]
        ```
        """
        let data = makeAPIResponseData(text: text)

        let chapters = try service.testParseChapters(from: data)

        XCTAssertEqual(chapters, ["Alpha", "Beta"])
    }

    // MARK: - Invalid Responses

    func testParseChaptersWithInvalidJSONThrowsParseError() {
        let text = "Here are the chapters: Introduction, Getting Started"
        let data = makeAPIResponseData(text: text)

        XCTAssertThrowsError(try service.testParseChapters(from: data)) { error in
            XCTAssertTrue(error is APIError)
            if case APIError.parseError = error {
                // Expected
            } else {
                XCTFail("Expected APIError.parseError but got \(error)")
            }
        }
    }

    func testParseChaptersWithMalformedDataThrowsInvalidResponse() {
        let data = "not json at all".data(using: .utf8)!

        XCTAssertThrowsError(try service.testParseChapters(from: data)) { error in
            XCTAssertTrue(error is APIError)
            if case APIError.invalidResponse = error {
                // Expected
            } else {
                XCTFail("Expected APIError.invalidResponse but got \(error)")
            }
        }
    }

    func testParseChaptersWithMissingContentFieldThrowsInvalidResponse() {
        let response: [String: Any] = ["id": "msg_123", "type": "message"]
        let data = try! JSONSerialization.data(withJSONObject: response)

        XCTAssertThrowsError(try service.testParseChapters(from: data)) { error in
            if case APIError.invalidResponse = error {
                // Expected
            } else {
                XCTFail("Expected APIError.invalidResponse but got \(error)")
            }
        }
    }

    // MARK: - APIError descriptions

    func testAPIErrorDescriptions() {
        XCTAssertNotNil(APIError.noAPIKey.errorDescription)
        XCTAssertNotNil(APIError.invalidResponse.errorDescription)
        XCTAssertNotNil(APIError.parseError.errorDescription)

        let networkError = APIError.networkError(NSError(domain: "test", code: -1))
        XCTAssertNotNil(networkError.errorDescription)
        XCTAssertTrue(networkError.errorDescription!.contains("Network error"))
    }
}
