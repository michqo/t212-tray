import Foundation

/// Errors surfaced by the T212 HTTP client.
enum T212Error: LocalizedError, Equatable {
    case missingCredentials
    case unauthorized
    case network(String)
    case decoding
    case server(Int)

    var errorDescription: String? {
        switch self {
        case .missingCredentials:
            return "No credentials set. Open Trading212 Companion to sign in."
        case .unauthorized:
            return "Invalid API key or secret."
        case .network(let message):
            return "Network error: \(message)"
        case .decoding:
            return "Unable to read response from Trading212."
        case .server(let code):
            return "Trading212 returned status \(code)."
        }
    }
}

/// Trading212 API client. Mirrors the logic in ../src/api.ts but uses
/// URLSession and reads credentials from the Keychain instead of .env.
enum T212API {
    private static let baseURL = URL(string: "https://live.trading212.com")!
    private static let accountPath = "/api/v0/equity/account/summary"
    private static let timeout: TimeInterval = 10

    /// Fetches the account summary. Throws `T212Error` on any failure.
    static func fetchAccountInfo() async throws -> AccountInfo {
        guard let creds = KeychainHelper.read() else {
            throw T212Error.missingCredentials
        }

        let url = baseURL.appendingPathComponent(accountPath)
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout

        let raw = "\(creds.apiKey):\(creds.apiSecret)"
        guard let token = raw.data(using: .utf8)?.base64EncodedString() else {
            throw T212Error.missingCredentials
        }
        request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw T212Error.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw T212Error.network("Invalid response")
        }

        switch http.statusCode {
        case 200:
            do {
                return try JSONDecoder().decode(AccountInfo.self, from: data)
            } catch {
                throw T212Error.decoding
            }
        case 401, 403:
            throw T212Error.unauthorized
        default:
            throw T212Error.server(http.statusCode)
        }
    }
}
