package io.bsoft.bmusic.android

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.util.concurrent.Executors

/** MediaStore often fires several change events for one scan; wait for them to settle. */
private const val CHANGE_DEBOUNCE_MS = 750L
private const val PERMISSION_REQUEST = 4711
private const val WRITE_REQUEST = 4712

/** Answers lib/platform/android_bridge.dart in the app. */
class BMusicPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.RequestPermissionsResultListener,
    PluginRegistry.ActivityResultListener,
    PluginRegistry.NewIntentListener {

    private lateinit var context: Context
    private lateinit var songs: SongStore
    private lateinit var shake: ShakeListener
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newFixedThreadPool(3)
    private val effects = SoundEffects()
    private val channels = mutableListOf<() -> Unit>()

    private var binding: ActivityPluginBinding? = null
    private val activity: Activity? get() = binding?.activity
    private var pendingPermission: MethodChannel.Result? = null
    private var pendingWrite: MethodChannel.Result? = null

    // Set up

    override fun onAttachedToEngine(engine: FlutterPlugin.FlutterPluginBinding) {
        context = engine.applicationContext
        songs = SongStore(context)
        shake = ShakeListener(context) { AppEvents.send("shake") }
        CrashSaver.install(context)

        val messenger = engine.binaryMessenger
        fun methods(name: String, handler: MethodChannel.MethodCallHandler) {
            val channel = MethodChannel(messenger, name)
            channel.setMethodCallHandler(handler)
            channels += { channel.setMethodCallHandler(null) }
        }
        fun events(name: String, handler: EventChannel.StreamHandler) {
            val channel = EventChannel(messenger, name)
            channel.setStreamHandler(handler)
            channels += { channel.setStreamHandler(null) }
        }
        methods("bmusic/android", this)
        methods("bmusic/effects", effects)
        events("bmusic/library_changes", LibraryChanges())
        events("bmusic/events", AppEvents)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channels.forEach { it() }
        channels.clear()
        shake.enabled = false
        effects.releaseAll()
        worker.shutdown()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
        binding.addActivityResultListener(this)
        binding.addOnNewIntentListener(this)
        val intent = binding.activity.intent
        // Not again when the app is reopened from the list of recent apps.
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!fromHistory) openFile(intent)
    }

    override fun onDetachedFromActivity() {
        pendingPermission?.success(hasPermission())
        pendingPermission = null
        pendingWrite?.success(false)
        pendingWrite = null
        binding?.run {
            removeRequestPermissionsResultListener(this@BMusicPlugin)
            removeActivityResultListener(this@BMusicPlugin)
            removeOnNewIntentListener(this@BMusicPlugin)
        }
        binding = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        this.binding = binding
        binding.addRequestPermissionsResultListener(this)
        binding.addActivityResultListener(this)
        binding.addOnNewIntentListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    // Calls from Dart

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "sdkVersion" -> result.success(Build.VERSION.SDK_INT)
            "hasPermission" -> result.success(hasPermission())
            "requestPermission" -> requestPermission(result)
            "openAppSettings" -> {
                start(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", context.packageName, null)))
                result.success(null)
            }
            "querySongs" -> inBackground(result) { songs.querySongs() }
            "artwork" -> {
                val id = call.long("id")
                val uri = call.argument<String>("uri")
                val size = call.argument<Int>("size")!!
                inBackground(result) { songs.loadArtwork(id, uri, size) }
            }
            "shareSong" -> {
                shareSong(call.long("id"), call.text("title"), call.text("artist"))
                result.success(null)
            }
            "shareText" -> {
                val send = Intent(Intent.ACTION_SEND)
                    .setType("text/plain")
                    .putExtra(Intent.EXTRA_SUBJECT, call.text("subject"))
                    .putExtra(Intent.EXTRA_TEXT, call.text("text"))
                start(Intent.createChooser(send, call.text("title")))
                result.success(null)
            }
            "requestWrite" -> requestWrite(call.long("id"), result)
            "replaceFile" -> {
                val id = call.long("id")
                val songPath = call.text("songPath")
                val path = call.text("path")
                inBackground(result) { songs.replaceFile(id, songPath, path); null }
            }
            "wallpaperColor" -> result.success(
                if (Build.VERSION.SDK_INT >= 31) context.getColor(android.R.color.system_accent1_500) else null
            )
            "setShakeDetection" -> {
                shake.enabled = call.argument<Boolean>("on") == true
                result.success(null)
            }
            "updateWidget" -> {
                NowPlayingWidget.update(
                    context,
                    WidgetContent(
                        title = call.argument("title"),
                        artist = call.argument("artist"),
                        playing = call.argument<Boolean>("playing") == true,
                        art = call.argument("art"),
                        labels = call.argument<Map<String, String>>("labels").orEmpty(),
                    )
                )
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun MethodCall.long(name: String) = argument<Number>(name)!!.toLong()
    private fun MethodCall.text(name: String) = argument<String>(name).orEmpty()

    private fun inBackground(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            val outcome = runCatching(work)
            main.post {
                outcome.fold(result::success) { result.error("failed", it.message ?: it.javaClass.simpleName, null) }
            }
        }
    }

    private fun start(intent: Intent) = context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))

    private fun shareSong(id: Long, title: String, artist: String) {
        val send = Intent(Intent.ACTION_SEND)
            .setType("audio/*")
            .putExtra(Intent.EXTRA_STREAM, SongStore.songUri(id))
            .putExtra(Intent.EXTRA_TEXT, "$title — $artist")
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        start(Intent.createChooser(send, title))
    }

    // Permissions

    private val audioPermission: String
        get() = if (Build.VERSION.SDK_INT >= 33) Manifest.permission.READ_MEDIA_AUDIO
        else Manifest.permission.READ_EXTERNAL_STORAGE

    private fun hasPermission() =
        context.checkSelfPermission(audioPermission) == PackageManager.PERMISSION_GRANTED

    private fun requestPermission(result: MethodChannel.Result) {
        val current = activity
        if (hasPermission() || current == null) {
            result.success(hasPermission())
            return
        }
        pendingPermission?.success(false)
        pendingPermission = result
        val wanted = buildList {
            add(audioPermission)
            // For the playback notification; music plays without it too.
            if (Build.VERSION.SDK_INT >= 33) add(Manifest.permission.POST_NOTIFICATIONS)
        }
        current.requestPermissions(wanted.toTypedArray(), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode != PERMISSION_REQUEST) return false
        pendingPermission?.success(hasPermission())
        pendingPermission = null
        return true
    }

    /** Android's "Allow BMusic to modify this file?" dialog. */
    private fun requestWrite(id: Long, result: MethodChannel.Result) {
        val current = activity
        if (Build.VERSION.SDK_INT < 30 || current == null) {
            result.success(false)
            return
        }
        pendingWrite?.success(false)
        pendingWrite = result
        val request = MediaStore.createWriteRequest(context.contentResolver, listOf(SongStore.songUri(id)))
        current.startIntentSenderForResult(request.intentSender, WRITE_REQUEST, null, 0, 0, 0)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != WRITE_REQUEST) return false
        pendingWrite?.success(resultCode == Activity.RESULT_OK)
        pendingWrite = null
        return true
    }

    // "Open with BMusic"

    override fun onNewIntent(intent: Intent): Boolean = openFile(intent)

    private fun openFile(intent: Intent): Boolean {
        val uri = intent.data
        if (intent.action != Intent.ACTION_VIEW || uri == null) return false
        // A rotated or rebuilt activity still has its old intent.
        if (intent.getBooleanExtra(HANDLED, false)) return true
        intent.putExtra(HANDLED, true)
        worker.execute {
            val file = OpenedFile.describe(context, uri)
            main.post { AppEvents.send("open", file) }
        }
        return true
    }

    private inner class LibraryChanges : EventChannel.StreamHandler {
        private var observer: ContentObserver? = null

        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            onCancel(null)
            val notify = Runnable { events.success(null) }
            observer = object : ContentObserver(main) {
                override fun onChange(selfChange: Boolean, uri: Uri?) {
                    main.removeCallbacks(notify)
                    main.postDelayed(notify, CHANGE_DEBOUNCE_MS)
                }
            }.also {
                context.contentResolver.registerContentObserver(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, true, it)
            }
        }

        override fun onCancel(arguments: Any?) {
            observer?.let { context.contentResolver.unregisterContentObserver(it) }
            observer = null
        }
    }

    private companion object {
        const val HANDLED = "io.bsoft.bmusic.handled"
    }
}
