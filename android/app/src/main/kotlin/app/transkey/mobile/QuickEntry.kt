package app.transkey.mobile

import android.content.Context
import android.content.res.Configuration
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.annotation.StringRes
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * Shared constants and helpers for the pull-only "quick entry points": the
 * Quick Settings tile, the launcher shortcuts and the home-screen widget.
 *
 * Every entry point tags its launch intent with [EXTRA_SOURCE] so the Dart
 * side can count which surface the user came from (`quick_entry` event).
 */
object QuickEntry {
    private const val TAG = "QuickEntry"

    /** Intent extra carrying where the user came from. */
    const val EXTRA_SOURCE = "transkey.quick_entry_source"

    const val SOURCE_TILE = "tile"
    const val SOURCE_SHORTCUT = "shortcut"
    const val SOURCE_WIDGET = "widget"

    /** MUST match the `quick_entry` sources accepted in lib/main.dart. */
    private val SOURCES = setOf(SOURCE_TILE, SOURCE_SHORTCUT, SOURCE_WIDGET)

    /** Deep link that opens the in-app camera; routed in app_router.dart. */
    fun cameraDeepLink(source: String): String = "transkey://camera?source=$source"

    /** Returns [raw] when it is a known source, otherwise null. */
    fun sanitizeSource(raw: String?): String? = raw?.takeIf { it in SOURCES }

    private const val REPORT_RETRIES = 6
    private const val REPORT_RETRY_MS = 500L

    /**
     * Fire the Dart `quick_entry` event through the pre-warmed engine's
     * bubble channel. On a cold start the Dart handler may not be wired yet
     * (notImplemented), so retry a few times before giving up. Analytics
     * must never block or break the translate flow, so every failure is
     * swallowed.
     */
    fun report(source: String?, attempt: Int = 0) {
        val safe = sanitizeSource(source) ?: return
        val engine = TransKeyApp.engine ?: return
        try {
            MethodChannel(engine.dartExecutor.binaryMessenger, BubbleService.METHOD_CHANNEL)
                .invokeMethod(
                    "quickEntry",
                    mapOf("source" to safe),
                    object : MethodChannel.Result {
                        override fun success(result: Any?) {}
                        override fun error(code: String, message: String?, details: Any?) {
                            Log.w(TAG, "quickEntry report failed: $code")
                        }
                        override fun notImplemented() {
                            if (attempt + 1 >= REPORT_RETRIES) return
                            Handler(Looper.getMainLooper()).postDelayed(
                                { report(safe, attempt + 1) },
                                REPORT_RETRY_MS,
                            )
                        }
                    },
                )
        } catch (e: Exception) {
            Log.w(TAG, "quickEntry report threw: ${e.message}")
        }
    }

    /** UI locales the app ships. MUST match _supportedUiLangs in locale_provider.dart. */
    private val APP_UI_LANGS = setOf(
        "en", "vi", "ar", "de", "es", "fr", "id", "it", "ja", "ko", "pt", "ru", "th", "zh",
    )

    /**
     * The app UI language for native surfaces: the user's explicit choice
     * (`tk_ui_locale`), otherwise the DEVICE language when we ship it,
     * otherwise English. Same rule as the Dart LocaleNotifier and the
     * keyboard, so the app, keyboard and bubble never disagree on first run.
     */
    fun uiLocaleCode(context: Context): String {
        val stored = context
            .getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.tk_ui_locale", null)
        if (!stored.isNullOrEmpty()) return stored
        // applicationContext: a caller may pass a context already localized.
        var lang = context.applicationContext.resources.configuration.locales.get(0).language
        if (lang == "in") lang = "id" // Java reports Indonesian as legacy "in"
        return if (lang in APP_UI_LANGS) lang else "en"
    }

    /**
     * Resolve a string in the in-app UI language (`tk_ui_locale`), matching
     * BubbleService.refreshLocale, so a toast does not follow the system
     * locale when the user picked another language inside the app.
     */
    fun localizedString(context: Context, @StringRes resId: Int): String {
        val code = uiLocaleCode(context)
        val config = Configuration(context.resources.configuration)
        config.setLocale(Locale.forLanguageTag(code))
        return context.createConfigurationContext(config).getString(resId)
    }
}
