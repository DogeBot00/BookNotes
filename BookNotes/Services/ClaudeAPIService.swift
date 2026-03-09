import Foundation
import UIKit

enum APIError: LocalizedError {
    case noAPIKey
    case networkError(Error)
    case invalidResponse
    case parseError

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            return "No API key configured."
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid response from API."
        case .parseError:
            return "Failed to parse chapter list from response."
        }
    }
}

class ClaudeAPIService {

    private let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private let model = "claude-sonnet-4-20250514"
    private let keyManager = APIKeyManager()

    // MARK: - Public

    func extractChapters(from images: [UIImage]) async throws -> [String] {
        let apiKey = keyManager.apiKey
        guard !apiKey.isEmpty else { throw APIError.noAPIKey }

        let request = try buildRequest(images: images, apiKey: apiKey)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }

        return try parseChapters(from: data)
    }

    // MARK: - Private

    private func buildRequest(images: [UIImage], apiKey: String) throws -> URLRequest {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("application/json", forHTTPHeaderField: "content-type")

        var contentArray: [[String: Any]] = []

        for image in images {
            guard let jpegData = image.jpegData(compressionQuality: 0.8) else { continue }
            let base64 = jpegData.base64EncodedString()

            contentArray.append([
                "type": "image",
                "source": [
                    "type": "base64",
                    "media_type": "image/jpeg",
                    "data": base64
                ]
            ])
        }

        contentArray.append([
            "type": "text",
            "text": "Extract all chapter titles from this table of contents image. Return ONLY a JSON array of strings with the chapter titles in order. No other text."
        ])

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "system": "You are a helpful assistant that extracts chapter titles from book table-of-contents images. Always respond with a valid JSON array of strings containing the chapter titles in order. Do not include chapter numbers, page numbers, or any other text — only the chapter title strings.",
            "messages": [
                [
                    "role": "user",
                    "content": contentArray
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    private func parseChapters(from data: Data) throws -> [String] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstText = content.first(where: { $0["type"] as? String == "text" }),
              let text = firstText["text"] as? String else {
            throw APIError.invalidResponse
        }

        // Try direct JSON parse first
        if let chapters = tryParseJSONArray(text) {
            return chapters
        }

        // Try extracting from code block (```json ... ``` or ``` ... ```)
        let codeBlockPattern = #"```(?:json)?\s*\n?([\s\S]*?)\n?```"#
        if let regex = try? NSRegularExpression(pattern: codeBlockPattern),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text) {
            let extracted = String(text[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if let chapters = tryParseJSONArray(extracted) {
                return chapters
            }
        }

        throw APIError.parseError
    }

    private func tryParseJSONArray(_ string: String) -> [String]? {
        guard let data = string.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: data) as? [String] else {
            return nil
        }
        return array
    }
}
