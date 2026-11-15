package app.transkey.mobile

import android.app.Activity
import android.app.StatusBarManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.graphics.drawable.Icon
import android.os.Build
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Lets the setup screen OFFER the quick entry points instead of describing
 * them: the home-screen widget and the Quick Settings tile exist, but nobody
 * finds a widget picker or a tile editor on their own.
 *
 * Both requests raise a SYSTEM confirmation the user must accept, so nothing
 * is ever added silently. Where the launcher or OS version cannot do it, the
 * Dart side falls back to written steps.
 */
object QuickEntryChannel {
    private const val TAG = "QuickEntryChannel"
    const val NAME = "transkey/quick_entry"

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, NAME).setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(
                    mapOf(
                        "widgetPinSupported" to widgetPinSupported(activity),
                        "widgetAdded" to widgetAdded(activity),
                        "tileRequestSupported" to
                            (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU),
                    ),
                )
                "requestPinWidget" -> result.success(requestPinWidget(activity))
                "requestAddTile" -> requestAddTile(activity, result)
                else -> result.notImplemented()
            }
        }
    }

    private fun widgetComponent(activity: Activity) =
        ComponentName(activity, QuickEntryWidgetProvider::class.java)

    private fun widgetPinSupported(activity: Activity): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return try {
            AppWidgetManager.getInstance(activity).isRequestPinAppWidgetSupported
        } catch (e: Exception) {
            false
        }
    }

    private fun widgetAdded(activity: Activity): Boolean = try {
        AppWidgetManager.getInstance(activity)
            .getAppWidgetIds(widgetComponent(activity)).isNotEmpty()
    } catch (e: Exception) {
        false
    }

    /** True when the launcher accepted the request and is showing its dialog. */
    private fun requestPinWidget(activity: Activity): Boolean {
        if (!widgetPinSupported(activity)) return false
        return try {
            AppWidgetManager.getInstance(activity)
                .requestPinAppWidget(widgetComponent(activity), null, null)
        } catch (e: Exception) {
            Log.w(TAG, "requestPinAppWidget failed: ${e.javaClass.simpleName}")
            false
        }
    }

    /**
     * Replies "added", "already_added", "dismissed" or "unsupported". The
     * system dialog is only available on Android 13+.
     */
    private fun requestAddTile(activity: Activity, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success("unsupported")
            return
        }
        var replied = false
        fun reply(value: String) {
            if (replied) return
            replied = true
            activity.runOnUiThread { result.success(value) }
        }
        try {
            val manager = activity.getSystemService(StatusBarManager::class.java)
            if (manager == null) {
                reply("unsupported")
                return
            }
            manager.requestAddTileService(
                ComponentName(activity, QuickTranslateTileService::class.java),
                activity.getString(R.string.quick_translate_copied),
                Icon.createWithResource(activity, R.drawable.ic_bubble_translate),
                activity.mainExecutor,
            ) { code ->
                reply(
                    when (code) {
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED -> "added"
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED -> "already_added"
                        StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_NOT_ADDED -> "dismissed"
                        // Any error code (bad component, app not visible, ...).
                        else -> "unsupported"
                    },
                )
            }
        } catch (e: Exception) {
            Log.w(TAG, "requestAddTileService failed: ${e.javaClass.simpleName}")
            reply("unsupported")
        }
    }
}
