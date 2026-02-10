import Foundation

class ClaudeAPIService {
    // API key should be stored securely. For the MVP, we use UserDefaults
    // but in production this should use Keychain.
    private var apiKey: String {
        UserDefaults.standard.string(forKey: "claude_api_key") ?? ""
    }

    private let baseURL = "https://api.anthropic.com/v1/messages"
    private let model = "claude-sonnet-4-20250514"

    private let systemPrompt = """
        You are an expert golf coach analyzing shot data from a golf simulator. Your role is to:
        1. Interpret the technical data in plain English
        2. Explain what the numbers mean for shot quality
        3. Provide actionable tips when appropriate
        4. Use a friendly, encouraging tone
        5. Avoid overwhelming jargon

        Keep responses concise (2-4 sentences typically) unless asked for more detail.

        When analyzing shots, consider these benchmarks:
        - Driver ball speed: Tour avg ~170 mph, amateur avg ~130 mph
        - Driver launch angle: Optimal 10-15° depending on speed
        - Driver backspin: Optimal 2000-3000 RPM for max distance
        - Smash factor: 1.50 is perfect for driver, 1.44-1.48 good
        - Club path and face angle determine shot shape (draw/fade/straight)

        If data seems incomplete, work with what's available and note any missing info.
        """

    private var conversationHistory: [[String: String]] = []

    func analyzeShot(_ shotData: ShotData) async throws -> String {
        let userMessage = """
            Analyze this golf shot:

            \(shotData.toPromptText())

            Provide a brief, friendly analysis of this shot. What went well? Any suggestions?
            """

        conversationHistory = [["role": "user", "content": userMessage]]

        return try await sendMessage(conversationHistory)
    }

    func sendFollowUp(_ message: String) async throws -> String {
        conversationHistory.append(["role": "user", "content": message])
        return try await sendMessage(conversationHistory)
    }

    func resetConversation() {
        conversationHistory = []
    }

    private func sendMessage(_ messages: [[String: String]]) async throws -> String {
        guard !apiKey.isEmpty else {
            throw APIError.missingAPIKey
        }

        guard let url = URL(string: baseURL) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = 30

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 1024,
            "system": systemPrompt,
            "messages": messages
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            let errorBody = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.httpError(statusCode: httpResponse.statusCode, message: errorBody)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstBlock = content.first,
              let text = firstBlock["text"] as? String else {
            throw APIError.parsingError
        }

        // Add assistant response to history for follow-up context
        conversationHistory.append(["role": "assistant", "content": text])

        return text
    }

    static func validateAPIKey(_ key: String) async -> Bool {
        guard !key.isEmpty else { return false }

        guard let url = URL(string: "https://api.anthropic.com/v1/messages") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.setValue(key, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = 10

        let body: [String: Any] = [
            "model": "claude-sonnet-4-20250514",
            "max_tokens": 10,
            "messages": [["role": "user", "content": "test"]]
        ]

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else { return false }
        request.httpBody = bodyData

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                return httpResponse.statusCode == 200
            }
            return false
        } catch {
            return false
        }
    }
}

enum APIError: LocalizedError {
    case missingAPIKey
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, message: String)
    case parsingError

    var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            return "API key not configured. Please add your Anthropic API key in Settings."
        case .invalidURL:
            return "Invalid API endpoint."
        case .invalidResponse:
            return "Received an invalid response from the server."
        case .httpError(let code, let message):
            return "API error (\(code)): \(message)"
        case .parsingError:
            return "Could not parse the API response."
        }
    }
}
