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

    /** The message to show: localized by code, else [fallback], else generic. */
    fun message(code: String?, fallback: String?, localized: (Int) -> String): String =
        messageRes(code)?.let(localized)
            ?: fallback?.takeIf { it.isNotBlank() }
            ?: localized(R.string.bubble_panel_translation_failed)
}
