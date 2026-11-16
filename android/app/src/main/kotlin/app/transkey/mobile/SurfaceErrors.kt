package app.transkey.mobile

/**
 * Maps the stable `errorCode` that Dart sends with `deliverResult`
 * (lib/features/translate/services/surface_translator.dart, SurfaceErrorCode)
 * to a localized string, so the keyboard and the bubble show errors in the
 * user's UI language instead of Dart's English fallback message.
 *
 * Unknown codes (a newer Dart build) fall back to Dart's message, then to
 * the generic "Translation failed".
 */
internal object SurfaceErrors {
    fun messageRes(code: String?): Int? = when (code) {
        "not_logged_in", "unauthorized" -> R.string.surface_error_sign_in
        "email_not_verified" -> R.string.surface_error_verify_email
        "feature_disabled" -> R.string.surface_error_paid_plan
        "text_too_long" -> R.string.surface_error_text_too_long
        "quota_exceeded" -> R.string.surface_error_quota
        "rate_limit" -> R.string.surface_error_rate_limit
        "maintenance" -> R.string.surface_error_maintenance
        "network" -> R.string.surface_error_network
        "timeout" -> R.string.surface_error_timeout
        "empty_response", "failed" -> R.string.bubble_panel_translation_failed
        else -> null
    }

    /**
     * String resource for a per-feature daily-limit message ("You have used
     * all N free replies today..."). Null for an unknown feature or a missing
     * or non-positive limit, so the caller falls back to the generic quota text.
     */
    fun limitMessageRes(feature: String?, limit: Int?): Int? {
        if (limit == null || limit <= 0) return null
        return when (feature) {
            "reply" -> R.string.surface_error_daily_limit_reply
            "refine" -> R.string.surface_error_daily_limit_refine
            "summarize" -> R.string.surface_error_daily_limit_summarize
            "explain" -> R.string.surface_error_daily_limit_explain
            else -> null
        }
    }

    /** Per-feature daily-limit text, or null when the data is unusable. */
    fun limitMessage(feature: String?, limit: Int?, formatted: (Int, Int) -> String): String? {
        val res = limitMessageRes(feature, limit) ?: return null
        return formatted(res, limit!!)
    }

    // Daily-limit detail of the latest keyboard request. The keyboard callback
    // type is fixed (translation, error, errorCode, scam), so the detail rides
    // beside it, keyed by request id, and is read with [takeLimit].
    private class Limit(val reqId: Long, val feature: String, val count: Int)

    @Volatile
    private var pendingLimit: Limit? = null

    fun stashLimit(reqId: Long, feature: String?, limit: Int?) {
        pendingLimit = if (feature != null && limitMessageRes(feature, limit) != null) {
            Limit(reqId, feature, limit!!)
        } else null
    }

    /**
     * Daily-limit text for keyboard request [reqId] (consumed), or null. The
     * keyboard strip is one short line that opens the upgrade screen on tap,
     * so its two features use a compact wording; the long sentence is clipped
     * at both ends there.
     */
    fun takeLimitMessage(reqId: Long, formatted: (Int, Int) -> String): String? {
        val l = pendingLimit ?: return null
        pendingLimit = null
        if (l.reqId != reqId) return null
        val compact = when (l.feature) {
            "reply" -> R.string.ime_daily_limit_reply
            "refine" -> R.string.ime_daily_limit_refine
            else -> null
        }
        if (compact != null) return formatted(compact, l.count)
        return limitMessage(l.feature, l.count, formatted)
    }

    /**
     * Like [message], but a quota_exceeded error carrying per-feature
     * daily-limit data shows the specific text (feature name + number).
     */
    fun message(
        code: String?,
        fallback: String?,
        limitFeature: String?,
        limitCount: Int?,
        formatted: (Int, Int) -> String,
        localized: (Int) -> String,
    ): String {
        if (code == "quota_exceeded") {
            limitMessage(limitFeature, limitCount, formatted)?.let { return it }
        }
        return message(code, fallback, localized)
    }

    /** The message to show: localized by code, else [fallback], else generic. */
    fun message(code: String?, fallback: String?, localized: (Int) -> String): String =
        messageRes(code)?.let(localized)
            ?: fallback?.takeIf { it.isNotBlank() }
            ?: localized(R.string.bubble_panel_translation_failed)
}
