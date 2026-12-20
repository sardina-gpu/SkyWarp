import Foundation

enum WarpAPIError: LocalizedError {
    case invalidRequest
    case transport(String)
    case server(status: Int, code: Int?, message: String?)
    case invalidResponse(String)
    case incompleteRegistration

    var errorDescription: String? {
        switch self {
        case .invalidRequest:
            return L10n.t("error.invalidRequest")
        case .transport(let detail):
            return L10n.t("error.network", detail)
        case .server(let status, let code, let message):
            if let code, let message, !message.isEmpty {
                return L10n.t("error.serverWithCode", code, message)
            }
            if let message, !message.isEmpty {
                return L10n.t("error.serverWithMessage", status, message)
            }
            return L10n.t("error.serverStatus", status)
        case .invalidResponse(let detail):
            return L10n.t("error.invalidResponse", detail)
        case .incompleteRegistration:
            return L10n.t("error.incompleteRegistration")
        }
    }
}

/// Thin client for the Cloudflare WARP consumer API (the same endpoints the
/// official 1.1.1.1 apps use). Only device registration, account and license
/// calls are implemented.
struct WarpAPI {
    static let baseURLString = "https://api.cloudflareclient.com/v0a5641"
    static let userAgent = "1.1.1.1/6.38.9-5641 (Android 16.0.0)"
    static let clientVersion = "a-6.38.9-5641"

    private let session: URLSession

    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.timeoutIntervalForRequest = 20
            configuration.timeoutIntervalForResource = 45
            configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            configuration.httpCookieStorage = nil
            configuration.httpShouldSetCookies = false
            self.session = URLSession(configuration: configuration)
        }
    }

    // MARK: - Public API

    /// Registers a new WARP device for the given WireGuard public key.
    func register(publicKey: String, model: String = "iPhone", osVersion: String = "18.0.0") async throws -> WarpRegistrationResponse {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        let body: [String: Any] = [
            "install_id": "",
            "fcm_token": "",
            "tos": formatter.string(from: Date()),
            "model": model,
            "serial_number": "",
            "locale": "en_US",
            "key": publicKey,
            "os_version": osVersion,
            "key_type": "curve25519",
            "tunnel_type": "wireguard"
        ]
        let data = try await send(method: "POST", path: "/reg", body: body)
        return try decode(WarpRegistrationResponse.self, from: data)
    }

    /// Toggles the `warp_enabled` flag on the registration.
    func setWarpEnabled(_ enabled: Bool, registrationId: String, token: String) async throws {
        _ = try await send(
            method: "PATCH",
            path: "/reg/\(registrationId)",
            body: ["warp_enabled": enabled],
            token: token
        )
    }

    /// Renames the device as shown in the official 1.1.1.1 app / account page.
    func updateDeviceName(_ name: String, registrationId: String, token: String) async throws {
        _ = try await send(
            method: "PATCH",
            path: "/reg/\(registrationId)",
            body: ["name": name],
            token: token
        )
    }

    /// Fetches the current account state (tier, usage, quota).
    func fetchAccount(registrationId: String, token: String) async throws -> WarpAccountInfo {
        let data = try await send(method: "GET", path: "/reg/\(registrationId)/account", token: token)
        guard let account = decodeAccount(from: data) else {
            throw WarpAPIError.invalidResponse(L10n.t("error.incompleteAccount"))
        }
        return account
    }

    /// Applies a WARP+ / Unlimited license key. Cloudflare answers with the updated
    /// account on success; when the body does not contain account fields, `nil` is
    /// returned and the caller should refresh the account explicitly.
    func applyLicense(_ license: String, registrationId: String, token: String) async throws -> WarpAccountInfo? {
        let data = try await send(
            method: "PUT",
            path: "/reg/\(registrationId)/account",
            body: ["license": license],
            token: token
        )
        return decodeAccount(from: data)
    }

    /// Deletes the device registration on Cloudflare.
    func deleteDevice(registrationId: String, token: String) async throws {
        _ = try await send(method: "DELETE", path: "/reg/\(registrationId)", token: token)
    }

    // MARK: - Transport

    private func send(method: String, path: String, body: [String: Any]? = nil, token: String? = nil) async throws -> Data {
        guard let url = URL(string: Self.baseURLString + path) else {
            throw WarpAPIError.invalidRequest
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(Self.clientVersion, forHTTPHeaderField: "CF-Client-Version")
        request.setValue("application/json; charset=UTF-8", forHTTPHeaderField: "Accept")
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.setValue("application/json; charset=UTF-8", forHTTPHeaderField: "Content-Type")
            do {
                request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])
            } catch {
                throw WarpAPIError.invalidRequest
            }
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw WarpAPIError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw WarpAPIError.invalidResponse(L10n.t("error.notHTTP"))
        }
        guard (200..<300).contains(http.statusCode) else {
            let envelope = try? decoder.decode(WarpErrorEnvelope.self, from: data)
            let first = envelope?.errors?.first
            throw WarpAPIError.server(status: http.statusCode, code: first?.code, message: first?.message)
        }
        return data
    }

    private var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try decoder.decode(type, from: data)
        } catch {
            throw WarpAPIError.invalidResponse(error.localizedDescription)
        }
    }

    /// Accepts either a bare account object or an envelope such as `{ "result": {...} }`.
    private func decodeAccount(from data: Data) -> WarpAccountInfo? {
        if let direct = try? decoder.decode(WarpAccountInfo.self, from: data), direct.hasAnyValue {
            return direct
        }
        if let envelope = try? decoder.decode(WarpAccountEnvelope.self, from: data), let result = envelope.result, result.hasAnyValue {
            return result
        }
        return nil
    }
}

private struct WarpErrorEnvelope: Decodable {
    struct Item: Decodable {
        let code: Int?
        let message: String?
    }

    let errors: [Item]?
}

private struct WarpAccountEnvelope: Decodable {
    let result: WarpAccountInfo?
}
