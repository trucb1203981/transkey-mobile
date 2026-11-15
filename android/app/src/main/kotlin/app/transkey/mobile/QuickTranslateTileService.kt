package app.transkey.mobile

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Quick Settings tile "Translate copied text". A tap collapses the panel and
 * starts [ClipboardTranslateActivity], which reads the clipboard once it has
 * focus. Pull-only: the tile never updates itself or posts anything.
 */
class QuickTranslateTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        val tile = qsTile ?: return
        // A launcher-style action, not an on/off toggle.
        tile.state = Tile.STATE_INACTIVE
        tile.label = getString(R.string.quick_translate_copied)
        tile.updateTile()
    }

    override fun onClick() {
        super.onClick()
        // Clipboard text is private; require the device to be unlocked first.
        if (isLocked) unlockAndRun { launch() } else launch()
    }

    private fun launch() {
        val intent = Intent(this, ClipboardTranslateActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            putExtra(QuickEntry.EXTRA_SOURCE, QuickEntry.SOURCE_TILE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            // API 34+: the Intent overload is deprecated and throws for apps
            // targeting 34+; the PendingIntent overload is required.
            val pending = PendingIntent.getActivity(
                this,
                REQUEST_CODE,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            startActivityAndCollapse(pending)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    companion object {
        private const val REQUEST_CODE = 7101
    }
}
