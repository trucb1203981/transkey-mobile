package app.transkey.mobile

import android.app.Activity
import android.content.ClipboardManager
import android.content.Intent
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.widget.Toast

/**
 * Invisible trampoline behind the quick entry points (Quick Settings tile,
 * launcher shortcut, home-screen widget): reads the clipboard and hands the
 * text to [ShareActivity] exactly like a plain-text share, so the existing
 * overlay translate flow runs without opening the main app.
 *
 * Android 10+ only lets the FOCUSED window read the clipboard, so the read
 * happens in [onWindowFocusChanged], never in [onCreate]. The theme is the
 * same transparent-but-not-translucent ShareActivityTheme that ShareActivity
 * already relies on to gain real input focus.
 *
 * Clipboard content is never logged.
 */
class ClipboardTranslateActivity : Activity() {

    private var source: String? = null
    private var handled = false
    private val handler = Handler(Looper.getMainLooper())

    // Some OEM builds deliver focus late or not at all for a window that
    // finishes quickly. Try once anyway after a short delay; on Android 10+
    // an unfocused read just returns null and lands on the "copy first" path.
    private val fallbackRunnable = Runnable {
        Log.w(TAG, "Focus fallback fired after ${FOCUS_FALLBACK_MS}ms")
        handleClipboard()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        source = QuickEntry.sanitizeSource(intent?.getStringExtra(QuickEntry.EXTRA_SOURCE))
        handler.postDelayed(fallbackRunnable, FOCUS_FALLBACK_MS)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) handleClipboard()
    }

    override fun onDestroy() {
        handler.removeCallbacks(fallbackRunnable)
        super.onDestroy()
    }

    private fun handleClipboard() {
        if (handled) return
        handled = true
        handler.removeCallbacks(fallbackRunnable)

        val text = readClipboardText()
        if (!text.isNullOrBlank()) {
            // Same shape as a plain-text share from another app (see
            // ShareActivity.extractText). The explicit component resolves to
            // the "translate" mode meta-data on ShareActivity itself.
            val share = Intent(this, ShareActivity::class.java).apply {
                action = Intent.ACTION_SEND
                type = "text/plain"
                putExtra(Intent.EXTRA_TEXT, text)
                source?.let { putExtra(QuickEntry.EXTRA_SOURCE, it) }
            }
            startActivity(share)
        } else {
            // Nothing to translate: say so, then open the app so the user
            // still lands somewhere useful. Count the entry here because this
            // path never reaches ShareActivity.
            QuickEntry.report(source)
            Toast.makeText(
                this,
                QuickEntry.localizedString(this, R.string.quick_copy_first),
                Toast.LENGTH_SHORT,
            ).show()
            val main = Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            }
            startActivity(main)
        }
        finish()
        overridePendingTransition(0, 0)
    }

    private fun readClipboardText(): String? = try {
        val cm = getSystemService(CLIPBOARD_SERVICE) as ClipboardManager
        val clip = cm.primaryClip?.takeIf { it.itemCount > 0 }
        val item = clip?.getItemAt(0)
        // Only real text counts: coerceToText on an image/file clip would
        // return its content URI, which is not something to translate.
        val raw = item?.text
            ?: if (clip?.description?.hasMimeType("text/*") == true) item?.coerceToText(this) else null
        raw?.toString()?.trim()
    } catch (e: Exception) {
        // SecurityException when the read is denied; message only, no content.
        Log.w(TAG, "Clipboard read failed: ${e.javaClass.simpleName}")
        null
    }

    companion object {
        private const val TAG = "ClipboardTranslate"
        private const val FOCUS_FALLBACK_MS = 600L
    }
}
