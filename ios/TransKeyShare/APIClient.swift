import Foundation

enum APIError: LocalizedError, Equatable {
    /// No token or device id in the App Group: the user never logged in to
    /// the app (or logged out). Distinct from `unauthorized`, which is a
    /// server 401 on a token we did send.
    case notLoggedIn
    case unauthorized
    case featureDisabled
    case deviceLimit
    case quotaExceeded
    /// The free daily allowance of ONE feature is used up (server 429 with
    /// `reason: feature_daily_limit`). `feature` is the server flag name.
    case featureDailyLimit(feature: String, limit: Int)
    case rateLimited
    case textTooLong
    case maintenance
    case networkError(String)
    case unknown(String)

    /// The 429 `quota_exceeded` body decides between the whole-account quota
    /// and one feature's allowance. Anything incomplete stays the plain quota
    /// case, so a message never shows a missing number.
    static func quotaError(from json: [String: Any]) -> APIError {
        guard json["reason"] as? String == "feature_daily_limit",
              let feature = json["feature"] as? String, !feature.isEmpty,
              let limit = (json["limit"] as? NSNumber)?.intValue, limit > 0
        else { return .quotaExceeded }
        return .featureDailyLimit(feature: feature, limit: limit)
    }

    var errorDescription: String? {
        switch self {
        case .notLoggedIn: return "Please log in to TransKey."
        case .unauthorized: return "Session expired. Please open the app to log in again."
        case .featureDisabled: return "This feature requires a paid plan."
        case .deviceLimit: return "Too many devices on free plan. Please upgrade."
        case .quotaExceeded: return "Daily quota exceeded. Try again tomorrow or upgrade."
        case .featureDailyLimit(_, let limit):
            return "Daily limit of \(limit) free uses reached. Try again tomorrow or upgrade."
        case .rateLimited: return "Too many requests. Please wait a moment."
        case .textTooLong: return "Text is too long."
        case .maintenance: return "Server is under maintenance. Please try again later."
        case .networkError(let msg): return msg
        case .unknown(let msg): return msg
        }
    }
}

extension APIError {
    /// Which button an error panel offers. The keyboard reuses one button
    /// for both: upgrade opens the paywall, openApp opens the app to log in.
    enum Action: Equatable { case none, upgrade, openApp }

    var action: Action {
        switch self {
        case .quotaExceeded, .featureDailyLimit: return .upgrade
        case .notLoggedIn, .unauthorized: return .openApp
        default: return .none
        }
    }

    /// Localization key per case, looked up in the `KB` table that both
    /// extensions share (ExtensionStrings.swift). `errorDescription` stays
    /// English for logs; users read `localizedMessage`.
    var messageKey: String {
        switch self {
        case .featureDailyLimit(let feature, _):
            switch feature {
            case "reply_translate": return "errDailyLimitReply"
            case "refine": return "errDailyLimitRefine"
            case "summarize": return "errDailyLimitSummarize"
            case "explain": return "errDailyLimitExplain"
            // A feature this build does not know: the plain quota text.
            default: return "errQuota"
            }
        case .notLoggedIn: return "errNotLoggedIn"
        case .unauthorized: return "errSessionExpired"
        case .featureDisabled: return "errFeatureDisabled"
        case .deviceLimit: return "errDeviceLimit"
        case .quotaExceeded: return "errQuota"
        case .rateLimited: return "errRateLimited"
        case .textTooLong: return "errTooLong"
        case .maintenance: return "errMaintenance"
        case .networkError: return "errNetwork"
        case .unknown: return "errGeneric"
        }
    }
}

/// Pure decision helpers for the keyboard and share extensions. Kept free of
/// UIKit so test/native/ios_extension_logic_test.swift can run them on a Mac.
/// They live here because this is the one Foundation-only file both
/// extension targets already compile.
enum ExtensionLogic {
    /// Same cap the keyboard applies to the clipboard before a request.
    static let maxInputChars = 3000
    /// Byte budget for reading a shared text file: far more than 3000
    /// characters need, small enough that a huge file cannot jetsam the
    /// share extension (~120MB cap).
    static let maxSharedFileBytes = 64 * 1024
    static let warmUpInterval: TimeInterval = 20

    static func requestPrecondition(token: String?, deviceID: String?) -> APIError? {
        guard let token, !token.isEmpty, let deviceID, !deviceID.isEmpty else {
            return .notLoggedIn
        }
        return nil
    }

    /// Mirrors lib/core/api/dio_client.dart on iOS: X-Platform is the real
    /// OS (the server's PlatformGuard does not know "mobile"), X-OS-Version
    /// the bare system version. X-Device-Name is left out: only login and
    /// register read it, and an extension never calls those.
    static func platformHeaders(osVersion: OperatingSystemVersion) -> [String: String] {
        ["X-Platform": "ios", "X-OS-Version": osVersionString(osVersion)]
    }

    /// Same shape as UIDevice.systemVersion, which device_info_plus sends
    /// from the app: "17.5", "17.5.1", "18.0" (patch only when non-zero).
    static func osVersionString(_ v: OperatingSystemVersion) -> String {
        v.patchVersion > 0
            ? "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
            : "\(v.majorVersion).\(v.minorVersion)"
    }

    struct TranslatePlan: Equatable {
        let sendScamCheck: Bool
        /// Cache mode the response is stored under.
        let storeMode: String
        /// Cache modes looked up, in order.
        let lookupModes: [String]
    }

    /// Reply never asks for a scam check (it is the user's own outgoing
    /// draft). A plain translate asks unless the caller says the text is the
    /// user's own draft. A response without the scam check must never land
    /// in the "translate" slot, or a later received-message lookup of the
    /// same text would hit it and silently lose its warning; the reverse is
    /// safe, so an own-draft lookup may reuse a scam-checked entry. Existing
    /// "translate" and "reply" keys are unchanged.
    static func translatePlan(isReply: Bool, scamCheck: Bool) -> TranslatePlan {
        if isReply { return TranslatePlan(sendScamCheck: false, storeMode: "reply", lookupModes: ["reply"]) }
        if scamCheck {
            return TranslatePlan(sendScamCheck: true, storeMode: "translate", lookupModes: ["translate"])
        }
        return TranslatePlan(sendScamCheck: false, storeMode: "translate_own",
                             lookupModes: ["translate_own", "translate"])
    }

    struct ScamWarning: Equatable {
        let high: Bool
        /// Server reason, trimmed; nil means show the generic hint.
        let reason: String?
    }

    /// The server omits "none", so a present low/high level means warn.
    static func scamWarning(in json: [String: Any]) -> ScamWarning? {
        guard let scam = json["scamRisk"] as? [String: Any],
              let level = scam["level"] as? String, level == "low" || level == "high" else { return nil }
        let reason = (scam["reason"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return ScamWarning(high: level == "high", reason: (reason?.isEmpty == false) ? reason : nil)
    }

    /// The result string of any endpoint, or nil when it is missing or blank.
    static func resultText(in json: [String: Any]) -> String? {
        let text = (json["translation"] as? String)
            ?? (json["result"] as? String)
            ?? (json["summary"] as? String)
            ?? (json["explanation"] as? String)
            ?? (json["refined"] as? String)
            ?? ""
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
    }

    /// True when the whole shared text is a single http(s) link.
    static func isBareWebURL(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              let url = URL(string: t), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", url.host?.isEmpty == false else { return false }
        return true
    }

    static func capInput(_ text: String) -> String {
        String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxInputChars))
    }

    /// Strict UTF-8 decode. When the bytes were cut at a byte budget, the
    /// last character may be split; back off up to 3 bytes to a boundary.
    static func decodeUTF8Prefix(_ data: Data, truncated: Bool) -> String? {
        if let s = String(data: data, encoding: .utf8) { return s }
        guard truncated else { return nil }
        for drop in 1...3 where data.count > drop {
            if let s = String(data: data.dropLast(drop), encoding: .utf8) { return s }
        }
        return nil
    }

    /// Read a shared text file with a byte budget, then trim and cap. Call
    /// off the main thread. nil = unreadable or not UTF-8 text.
    static func readSharedTextFile(_ url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        let data = handle.readData(ofLength: maxSharedFileBytes + 1)
        let truncated = data.count > maxSharedFileBytes
        guard let text = decodeUTF8Prefix(truncated ? data.prefix(maxSharedFileBytes) : data,
                                          truncated: truncated) else { return nil }
        return capInput(text)
    }

    static func shouldWarm(now: Date, last: Date?, interval: TimeInterval = warmUpInterval) -> Bool {
        guard let last else { return true }
        return now.timeIntervalSince(last) >= interval
    }
}

/// Thread-safe "finish once" latch: a watchdog and a late completion handler
/// race to end the same loading state, and only the first one may act.
final class OnceGate {
    private let lock = NSLock()
    private var fired = false

    func fire() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if fired { return false }
        fired = true
        return true
    }
}

class APIClient {

    private let store = AppGroupStore.shared

    private var baseURL: String { store.apiBaseURL }

    /// Resolved once: the OS version cannot change while the process lives.
    private static let platformHeaders = ExtensionLogic.platformHeaders(
        osVersion: ProcessInfo.processInfo.operatingSystemVersion)

    private static let warmLock = NSLock()
    private static var lastWarm: Date?

    private func makeRequest(endpoint: String, body: [String: Any]? = nil) throws -> URLRequest {
        if let missing = ExtensionLogic.requestPrecondition(token: store.token, deviceID: store.deviceID) {
            throw missing
        }
        let token = store.token ?? ""
        let deviceID = store.deviceID ?? ""
        guard let url = URL(string: "\(baseURL)\(endpoint)") else {
            throw APIError.unknown("Invalid server address")
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        // Default is 60s: a hung connection would pin the keyboard's
        // actionInFlight spinner for a full minute. Server p95 is a few
        // seconds, so fail fast and let the user retry.
        request.timeoutInterval = 15
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(deviceID, forHTTPHeaderField: "X-Device-ID")
        for (field, value) in Self.platformHeaders {
            request.setValue(value, forHTTPHeaderField: field)
        }
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        if let body = body {
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }

        return request
    }

    func translate(
        text: String,
        targetLang: String,
        sourceLang: String? = nil,
        isReply: Bool = false,
        scamCheck: Bool = true
    ) async throws -> [String: Any] {
        // Smart cache: an identical request reuses the stored result with no
        // paid API round-trip (mirrors the Flutter app's BubbleTranslateCache,
        // shared across the keyboard + share extensions via the App Group).
        let plan = ExtensionLogic.translatePlan(isReply: isReply, scamCheck: scamCheck)
        let normalizedSource = (sourceLang.map { $0.isEmpty ? "auto" : $0 }) ?? "auto"
        func key(_ mode: String) -> String {
            AppGroupStore.translateCacheKey(
                text: text, mode: mode, targetLang: targetLang, sourceLang: normalizedSource)
        }
        for mode in plan.lookupModes {
            if let cached = store.cachedTranslation(forKey: key(mode)) { return cached }
        }
        let cacheKey = key(plan.storeMode)

        var body: [String: Any] = ["text": text, "targetLang": targetLang]
        if let src = sourceLang, src != "auto" { body["sourceLang"] = src }
        if isReply { body["isReply"] = true }
        // Ask for a scam warning on a RECEIVED message only: reply and the
        // keyboard's own-draft translate send the user's own text. Server
        // gates it on the plan's scam_detection flag + conversational text.
        if plan.sendScamCheck { body["scamCheck"] = true }
        let json = try await performRequest(endpoint: "/translate", body: body)
        if hasUsableResult(json) { store.storeTranslation(json, forKey: cacheKey) }
        return json
    }

    func summarize(text: String, targetLang: String) async throws -> [String: Any] {
        let cacheKey = AppGroupStore.translateCacheKey(
            text: text, mode: "summarize", targetLang: targetLang, sourceLang: "auto")
        if let cached = store.cachedTranslation(forKey: cacheKey) { return cached }
        let json = try await performRequest(endpoint: "/summarize", body: ["text": text, "targetLang": targetLang])
        if hasUsableResult(json) { store.storeTranslation(json, forKey: cacheKey) }
        return json
    }

    func explain(text: String, targetLang: String) async throws -> [String: Any] {
        let cacheKey = AppGroupStore.translateCacheKey(
            text: text, mode: "explain", targetLang: targetLang, sourceLang: "auto")
        if let cached = store.cachedTranslation(forKey: cacheKey) { return cached }
        let json = try await performRequest(endpoint: "/explain", body: ["text": text, "targetLang": targetLang])
        if hasUsableResult(json) { store.storeTranslation(json, forKey: cacheKey) }
        return json
    }

    func refine(text: String) async throws -> [String: Any] {
        // Refine depends only on the input text (no langs), so target/source
        // stay empty in the key.
        let cacheKey = AppGroupStore.translateCacheKey(
            text: text, mode: "refine", targetLang: "", sourceLang: "")
        if let cached = store.cachedTranslation(forKey: cacheKey) { return cached }
        let json = try await performRequest(endpoint: "/refine", body: ["text": text])
        if hasUsableResult(json) { store.storeTranslation(json, forKey: cacheKey) }
        return json
    }

    /// Only cache a response that actually carries a usable result string -
    /// never cache an empty/garbage body so a transient bad response can't get
    /// pinned (matches the Flutter path, which skips caching empty output).
    private func hasUsableResult(_ json: [String: Any]) -> Bool {
        let text = (json["translation"] as? String)
            ?? (json["result"] as? String)
            ?? (json["summary"] as? String)
            ?? (json["explanation"] as? String)
            ?? (json["refined"] as? String)
            ?? ""
        return !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Open the TLS connection early so the handshake overlaps the keyboard's
    /// field walk: fire-and-forget HEAD to the API base URL on the same
    /// shared session the real request uses, at most once per 20s, only when
    /// a token exists, every error ignored.
    func warmUpConnection() {
        guard ExtensionLogic.requestPrecondition(token: store.token, deviceID: store.deviceID) == nil,
              let url = URL(string: baseURL) else { return }
        let now = Date()
        Self.warmLock.lock()
        let go = ExtensionLogic.shouldWarm(now: now, last: Self.lastWarm)
        if go { Self.lastWarm = now }
        Self.warmLock.unlock()
        guard go else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 10
        URLSession.shared.dataTask(with: request) { _, _, _ in }.resume()
    }

    private func performRequest(endpoint: String, body: [String: Any]? = nil) async throws -> [String: Any] {
        let request = try makeRequest(endpoint: endpoint, body: body)

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError.networkError(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.networkError("Invalid response")
        }

        if http.statusCode == 401 {
            throw APIError.unauthorized
        }
        if http.statusCode == 403 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let code = json["code"] as? String ?? json["error"] as? String ?? ""
                if code == "feature_disabled" { throw APIError.featureDisabled }
                if code == "device_limit" { throw APIError.deviceLimit }
            }
            throw APIError.featureDisabled
        }
        if http.statusCode == 413 {
            throw APIError.textTooLong
        }
        if http.statusCode == 429 {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                let code = json["code"] as? String ?? ""
                if code == "quota_exceeded" { throw APIError.quotaError(from: json) }
            }
            throw APIError.rateLimited
        }
        if http.statusCode == 503 {
            throw APIError.maintenance
        }
        guard http.statusCode >= 200 && http.statusCode < 300 else {
            throw APIError.unknown("Error \(http.statusCode)")
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw APIError.unknown("Invalid response body")
        }

        return json
    }
}
