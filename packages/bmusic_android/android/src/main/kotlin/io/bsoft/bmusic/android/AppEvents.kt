package io.bsoft.bmusic.android

import io.flutter.plugin.common.EventChannel

/**
 * Things that happen outside the app's own screens: a shake, a widget button, an opened file.
 * They may come before Dart has started, so they wait until it listens. Main thread only.
 */
internal object AppEvents : EventChannel.StreamHandler {
    private var sink: EventChannel.EventSink? = null
    private val waiting = mutableListOf<Map<String, Any?>>()

    /** Whether the app's Dart side is running. */
    val isListening: Boolean get() = sink != null

    fun send(type: String, file: Map<String, Any?>? = null) {
        val event = mapOf("type" to type, "file" to file)
        sink?.success(event) ?: waiting.add(event)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        waiting.forEach(events::success)
        waiting.clear()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }
}
