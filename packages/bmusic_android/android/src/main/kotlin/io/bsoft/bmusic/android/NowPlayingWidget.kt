package io.bsoft.bmusic.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.widget.RemoteViews

internal class WidgetContent(
    val title: String? = null,
    val artist: String? = null,
    val playing: Boolean = false,
    /** The cover as an image file. */
    val art: ByteArray? = null,
    /** Texts in the app's language: play, pause, next, previous and idle. */
    val labels: Map<String, String> = emptyMap(),
)

/**
 * The "Now playing" home-screen widget. The app pushes every change with [update]. When Android
 * asks for a redraw while the app is closed, the last song is shown from a small saved copy.
 */
class NowPlayingWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        manager.updateAppWidget(ids, render(context, current ?: saved(context)))
    }

    /** One of the buttons was pressed. */
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action?.removePrefix(ACTION_PREFIX)
        if (action == null || action == intent.action) return super.onReceive(context, intent)
        if (AppEvents.isListening) return AppEvents.send(action)
        // BMusic is closed: wait for it to load, then play where it stopped.
        AppEvents.send("play")
        wakeApp(context.applicationContext)
    }

    /**
     * Starts the app without a screen, by connecting to its playback service for a while. Once
     * music plays, the service keeps itself running.
     */
    private fun wakeApp(app: Context) {
        val service = Intent(MEDIA_BROWSER_SERVICE).setClassName(app, PLAYBACK_SERVICE)
        val connection = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName, binder: IBinder) = Unit
            override fun onServiceDisconnected(name: ComponentName) = Unit
        }
        if (app.bindService(service, connection, Context.BIND_AUTO_CREATE)) {
            Handler(Looper.getMainLooper()).postDelayed({ app.unbindService(connection) }, WAKE_MS)
        }
    }

    internal companion object {
        private const val ACTION_PREFIX = "io.bsoft.bmusic.widget."
        private const val PREFS = "now_playing_widget"
        private const val WAKE_MS = 30_000L
        private const val MEDIA_BROWSER_SERVICE = "android.media.browse.MediaBrowserService"

        /** From the audio_service package. */
        private const val PLAYBACK_SERVICE = "com.ryanheise.audioservice.AudioService"

        /** What the widget shows, while the app runs. */
        private var current: WidgetContent? = null

        fun update(context: Context, content: WidgetContent) {
            current = content
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("title", content.title)
                .putString("artist", content.artist)
                .apply()
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, NowPlayingWidget::class.java))
            if (ids.isNotEmpty()) manager.updateAppWidget(ids, render(context, content))
        }

        private fun saved(context: Context): WidgetContent {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            return WidgetContent(prefs.getString("title", null), prefs.getString("artist", null))
        }

        private fun render(context: Context, content: WidgetContent) =
            RemoteViews(context.packageName, R.layout.widget_now_playing).apply {
                fun label(key: String, fallback: Int) = content.labels[key] ?: context.getString(fallback)

                setTextViewText(R.id.widget_title, content.title ?: context.getString(R.string.bmusic_widget_title))
                setTextViewText(R.id.widget_artist, content.artist ?: label("idle", R.string.bmusic_widget_idle))

                val art = content.art?.let(::decode)
                if (art != null) {
                    setImageViewBitmap(R.id.widget_art, art)
                    setViewPadding(R.id.widget_art, 0, 0, 0, 0)
                } else {
                    setImageViewResource(R.id.widget_art, R.drawable.ic_widget_music)
                    val inset = context.resources.getDimensionPixelSize(R.dimen.widget_art_placeholder_padding)
                    setViewPadding(R.id.widget_art, inset, inset, inset, inset)
                }

                val toggle = if (content.playing) "pause" else "play"
                setImageViewResource(
                    R.id.widget_play_pause,
                    if (content.playing) R.drawable.ic_widget_pause else R.drawable.ic_widget_play
                )
                setContentDescription(R.id.widget_play_pause, label(toggle, R.string.bmusic_widget_play))
                setContentDescription(R.id.widget_previous, label("previous", R.string.bmusic_widget_previous))
                setContentDescription(R.id.widget_next, label("next", R.string.bmusic_widget_next))

                setOnClickPendingIntent(R.id.widget_previous, button(context, "previous"))
                setOnClickPendingIntent(R.id.widget_play_pause, button(context, toggle))
                setOnClickPendingIntent(R.id.widget_next, button(context, "next"))
                context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
                    setOnClickPendingIntent(
                        R.id.widget_root,
                        PendingIntent.getActivity(
                            context, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
                        )
                    )
                }
            }

        private fun button(context: Context, action: String): PendingIntent = PendingIntent.getBroadcast(
            context, 0,
            Intent(context, NowPlayingWidget::class.java).setAction(ACTION_PREFIX + action),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )

        /** Widgets may only carry small pictures. */
        private fun decode(bytes: ByteArray): Bitmap? {
            val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, size)
            val shorter = minOf(size.outWidth, size.outHeight)
            if (shorter <= 0) return null
            val options = BitmapFactory.Options().apply { inSampleSize = maxOf(1, shorter / 192) }
            return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        }
    }
}
