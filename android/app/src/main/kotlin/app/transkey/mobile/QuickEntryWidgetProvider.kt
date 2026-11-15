package app.transkey.mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews

/**
 * Home-screen widget (4x1, resizable) with two tap targets: translate the
 * copied text, and open camera translate. Static content only: no periodic
 * updates (updatePeriodMillis = 0) and no background work; onUpdate just
 * (re)binds the two PendingIntents.
 */
class QuickEntryWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val views = RemoteViews(context.packageName, R.layout.quick_entry_widget).apply {
            setOnClickPendingIntent(R.id.quick_widget_translate, translateIntent(context))
            setOnClickPendingIntent(R.id.quick_widget_camera, cameraIntent(context))
        }
        for (id in appWidgetIds) appWidgetManager.updateAppWidget(id, views)
    }

    private fun translateIntent(context: Context): PendingIntent {
        val intent = Intent(context, ClipboardTranslateActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            putExtra(QuickEntry.EXTRA_SOURCE, QuickEntry.SOURCE_WIDGET)
        }
        return PendingIntent.getActivity(context, REQUEST_TRANSLATE, intent, FLAGS)
    }

    private fun cameraIntent(context: Context): PendingIntent {
        // Explicit component + transkey:// data: app_links hands the URI to
        // the router, which applies the camera plan gate.
        val intent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse(QuickEntry.cameraDeepLink(QuickEntry.SOURCE_WIDGET)),
            context,
            MainActivity::class.java,
        ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
        return PendingIntent.getActivity(context, REQUEST_CAMERA, intent, FLAGS)
    }

    companion object {
        private const val REQUEST_TRANSLATE = 7201
        private const val REQUEST_CAMERA = 7202

        // targetSdk 31+ requires an explicit mutability flag; nothing fills
        // these intents in, so IMMUTABLE.
        private const val FLAGS =
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    }
}
