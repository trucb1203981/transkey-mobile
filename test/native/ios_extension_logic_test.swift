import Foundation

// Decision-logic checks for the iOS keyboard + share extensions. Compile with
// the shared Foundation-only sources (no UIKit):
//   swiftc -o /tmp/ios_ext_logic ios/TransKeyShare/APIClient.swift \
//     ios/TransKeyShare/ExtensionStrings.swift \
//     ios/Runner/AppGroupStore.swift test/native/ios_extension_logic_test.swift
//   /tmp/ios_ext_logic
@main
struct IOSExtensionLogicTest {
    static func main() {
        var assertions = 0
        func check(_ condition: Bool, _ message: String) {
            precondition(condition, message)
            assertions += 1
        }

        // 1. Scam warning: server omits "none"; low/high warn; reason or nil.
        check(ExtensionLogic.scamWarning(in: ["translation": "x"]) == nil, "No scamRisk -> no warning")
        check(ExtensionLogic.scamWarning(in: ["scamRisk": ["level": "none"]]) == nil, "none -> no warning")
        check(ExtensionLogic.scamWarning(in: ["scamRisk": ["level": "weird"]]) == nil, "Unknown level -> no warning")
        check(ExtensionLogic.scamWarning(in: ["scamRisk": ["level": "low"]])
              == ExtensionLogic.ScamWarning(high: false, reason: nil), "low without reason")
        check(ExtensionLogic.scamWarning(in: ["scamRisk": ["level": "high", "reason": "  Asks for an OTP. "]])
              == ExtensionLogic.ScamWarning(high: true, reason: "Asks for an OTP."), "high with trimmed reason")
        check(ExtensionLogic.scamWarning(in: ["scamRisk": ["level": "high", "reason": "   "]])
              == ExtensionLogic.ScamWarning(high: true, reason: nil), "Blank reason -> generic hint")

        // 2. Missing credentials are "not logged in", never "session expired".
        check(ExtensionLogic.requestPrecondition(token: nil, deviceID: "d") == .notLoggedIn, "No token")
        check(ExtensionLogic.requestPrecondition(token: "", deviceID: "d") == .notLoggedIn, "Empty token")
        check(ExtensionLogic.requestPrecondition(token: "t", deviceID: nil) == .notLoggedIn, "No device id")
        check(ExtensionLogic.requestPrecondition(token: "t", deviceID: "d") == nil, "Both present")
        check(APIError.notLoggedIn.action == .openApp, "Not logged in -> open app")
        check(APIError.unauthorized.action == .openApp, "Session expired -> open app")
        check(APIError.quotaExceeded.action == .upgrade, "Quota -> upgrade")
        check(APIError.rateLimited.action == .none, "Rate limit -> no button")
        check(APIError.notLoggedIn.errorDescription == "Please log in to TransKey.", "Android-parity copy")
        check(APIError.notLoggedIn.messageKey != APIError.unauthorized.messageKey, "Distinct keys")

        // 3a. Empty result is not a result.
        check(ExtensionLogic.resultText(in: ["translation": "  \n"]) == nil, "Blank translation")
        check(ExtensionLogic.resultText(in: [:]) == nil, "Missing translation")
        check(ExtensionLogic.resultText(in: ["refined": "Hi"]) == "Hi", "Refined key")
        // 3b. A bare link is not text to translate.
        check(ExtensionLogic.isBareWebURL("https://example.com/a?b=1"), "https link")
        check(ExtensionLogic.isBareWebURL("  http://x.vn  \n"), "Padded http link")
        check(!ExtensionLogic.isBareWebURL("see https://example.com now"), "Link inside a sentence")
        check(!ExtensionLogic.isBareWebURL("hello"), "Plain word")
        check(!ExtensionLogic.isBareWebURL("file:///tmp/a.txt"), "File URL is not a web link")
        // 3c. Same 3000-character cap as the keyboard clipboard, after trim.
        check(ExtensionLogic.capInput("  abc  ") == "abc", "Trim")
        check(ExtensionLogic.capInput(String(repeating: "á", count: 5000)).count == 3000, "Cap at 3000")
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("tk_share_cap_test.txt")
        let big = String(repeating: "Xin chào thế giới ", count: 20_000) // ~400 KB
        try? big.data(using: .utf8)?.write(to: tmp)
        let read = ExtensionLogic.readSharedTextFile(tmp)
        check(read != nil && read!.count == 3000, "Big file read is capped: \(read?.count ?? -1)")
        try? "  short  ".data(using: .utf8)?.write(to: tmp)
        check(ExtensionLogic.readSharedTextFile(tmp) == "short", "Small file read whole")
        try? Data([0xFF, 0xFE, 0x00, 0xD8]).write(to: tmp)
        check(ExtensionLogic.readSharedTextFile(tmp) == nil, "Binary file is not text")
        // A byte cap that splits a multi-byte character must still decode.
        let split = Data("aé".utf8).dropLast()
        check(ExtensionLogic.decodeUTF8Prefix(Data(split), truncated: true) == "a", "Split char dropped")
        check(ExtensionLogic.decodeUTF8Prefix(Data(split), truncated: false) == nil, "Untruncated invalid stays invalid")
        // 3d. A load gate finishes exactly once (watchdog vs late callback).
        let gate = OnceGate()
        check(gate.fire(), "First finish wins")
        check(!gate.fire(), "Second finish ignored")

        // 5. Same platform headers as the Flutter app on iOS.
        let h = ExtensionLogic.platformHeaders(
            osVersion: OperatingSystemVersion(majorVersion: 17, minorVersion: 5, patchVersion: 1))
        check(h["X-Platform"] == "ios", "Platform ios, not mobile")
        check(h["X-OS-Version"] == "17.5.1", "Version with patch")
        check(ExtensionLogic.osVersionString(
            OperatingSystemVersion(majorVersion: 18, minorVersion: 0, patchVersion: 0)) == "18.0",
              "UIDevice.systemVersion style: no .0 patch")

        // 6. Own-draft translate skips the scam check; cache stays safe.
        let received = ExtensionLogic.translatePlan(isReply: false, scamCheck: true)
        check(received.sendScamCheck && received.storeMode == "translate"
              && received.lookupModes == ["translate"], "Received message: unchanged")
        let own = ExtensionLogic.translatePlan(isReply: false, scamCheck: false)
        check(!own.sendScamCheck, "Own draft: no scamCheck")
        check(own.storeMode != "translate", "Own draft never fills the scam-checked slot")
        check(own.lookupModes.contains("translate"), "Own draft may reuse a scam-checked result")
        let reply = ExtensionLogic.translatePlan(isReply: true, scamCheck: true)
        check(!reply.sendScamCheck && reply.storeMode == "reply" && reply.lookupModes == ["reply"],
              "Reply: never scamCheck, key unchanged")

        // 7. Warm-up throttle.
        let t0 = Date(timeIntervalSince1970: 1_000)
        check(ExtensionLogic.shouldWarm(now: t0, last: nil), "First tap warms")
        check(!ExtensionLogic.shouldWarm(now: t0.addingTimeInterval(5), last: t0), "Within 20s: skip")
        check(ExtensionLogic.shouldWarm(now: t0.addingTimeInterval(21), last: t0), "After 20s: warm")

        // Per-feature daily allowance: the 429 body picks the case, and an
        // incomplete body stays the plain quota case.
        let limitBody: [String: Any] = ["code": "quota_exceeded", "reason": "feature_daily_limit",
                                        "feature": "reply_translate", "limit": 5]
        check(APIError.quotaError(from: limitBody) == .featureDailyLimit(feature: "reply_translate", limit: 5),
              "Feature limit body -> featureDailyLimit")
        check(APIError.quotaError(from: ["code": "quota_exceeded"]) == .quotaExceeded, "Plain quota body")
        check(APIError.quotaError(from: ["reason": "feature_daily_limit", "feature": "refine"]) == .quotaExceeded,
              "Missing limit -> plain quota")
        check(APIError.quotaError(from: ["reason": "feature_daily_limit", "feature": "refine", "limit": 0])
              == .quotaExceeded, "Zero limit -> plain quota")
        check(APIError.featureDailyLimit(feature: "refine", limit: 5).action == .upgrade, "Limit offers upgrade")
        check(APIError.featureDailyLimit(feature: "refine", limit: 5).messageKey == "errDailyLimitRefine",
              "Refine key")
        check(APIError.featureDailyLimit(feature: "new_thing", limit: 5).messageKey == "errQuota",
              "Unknown feature -> plain quota text")

        // String tables: every locale has every key, and the number lands.
        check(KB.coverageGaps().isEmpty, "String table gaps: \(KB.coverageGaps().prefix(5))")
        for feature in ["reply_translate", "refine", "summarize", "explain"] {
            let text = APIError.featureDailyLimit(feature: feature, limit: 5).localizedMessage
            check(text.contains("5") && !text.contains("{n}") && !text.hasPrefix("err"),
                  "Daily limit text for \(feature): \(text)")
        }
        check(APIError.quotaExceeded.localizedMessage == KB.t("errQuota"), "Plain quota text unchanged")
        check(KB.t("summarize") != "summarize" && KB.t("linkHint") != "linkHint", "Share strings resolve")

        print("ios_extension_logic_test: \(assertions) assertions passed")
    }
}
