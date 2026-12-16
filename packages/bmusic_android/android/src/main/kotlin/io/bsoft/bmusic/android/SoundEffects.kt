// Android prefers its own Spatializer over Virtualizer now, but that one cannot be set by apps.
@file:Suppress("DEPRECATION")

package io.bsoft.bmusic.android

import android.media.audiofx.AudioEffect
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.LoudnessEnhancer
import android.media.audiofx.Virtualizer
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

private const val TAG = "BMusicEffects"

/**
 * Equalizer, bass boost, surround and loudness, for each audio session of the player. Phones
 * differ in what they support, and some refuse effects altogether: then they are simply missing.
 */
internal class SoundEffects : MethodChannel.MethodCallHandler {
    private class Session(id: Int) {
        val equalizer = create("equalizer") { Equalizer(0, id) }
        val bass = create("bass boost") { BassBoost(0, id) }?.takeIf { it.strengthSupported }
        val virtualizer = create("virtualizer") { Virtualizer(0, id) }?.takeIf { it.strengthSupported }
        val loudness = create("loudness") { LoudnessEnhancer(id) }

        private fun <T : AudioEffect> create(name: String, block: () -> T): T? = try {
            block()
        } catch (error: Exception) {
            Log.w(TAG, "$name is not available", error)
            null
        }

        fun release() = listOfNotNull(equalizer, bass, virtualizer, loudness).forEach { runCatching { it.release() } }
    }

    private val sessions = mutableMapOf<Int, Session>()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("session") ?: 0
        when (call.method) {
            "open" -> {
                sessions.remove(id)?.release()
                // Session 0 is the sound of the whole phone.
                if (id <= 0) return result.success(null)
                val session = Session(id)
                sessions[id] = session
                result.success(describe(session))
            }
            "apply" -> {
                sessions[id]?.let { session -> runCatching { apply(session, call) }.onFailure { Log.w(TAG, "Not applied", it) } }
                result.success(null)
            }
            "release" -> {
                sessions.remove(id)?.release()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun releaseAll() {
        sessions.values.forEach { it.release() }
        sessions.clear()
    }

    private fun describe(session: Session): Map<String, Any> {
        val equalizer = session.equalizer
        val described = equalizer?.let { runCatching { bands(it) to presets(it) }.getOrNull() }
        return mapOf(
            "bands" to described?.first.orEmpty(),
            "presets" to described?.second.orEmpty(),
            "bassBoost" to (session.bass != null),
            "virtualizer" to (session.virtualizer != null),
            "loudness" to (session.loudness != null),
        )
    }

    private fun bands(equalizer: Equalizer): List<Map<String, Int>> {
        val (min, max) = equalizer.bandLevelRange.map { it.toInt() }
        return (0 until equalizer.numberOfBands).map { band ->
            mapOf("frequency" to equalizer.getCenterFreq(band.toShort()) / 1000, "min" to min, "max" to max)
        }
    }

    /** The phone's presets with their levels, read by selecting each one for a moment. */
    private fun presets(equalizer: Equalizer): List<Map<String, Any>> =
        (0 until equalizer.numberOfPresets).map { preset ->
            equalizer.usePreset(preset.toShort())
            mapOf(
                "name" to equalizer.getPresetName(preset.toShort()),
                "levels" to (0 until equalizer.numberOfBands).map { equalizer.getBandLevel(it.toShort()).toInt() },
            )
        }

    private fun apply(session: Session, call: MethodCall) {
        val levels = call.argument<List<Int>>("levels").orEmpty()
        session.equalizer?.run {
            levels.take(numberOfBands.toInt()).forEachIndexed { band, level -> setBandLevel(band.toShort(), level.toShort()) }
            enabled = levels.isNotEmpty()
        }
        val bass = call.argument<Int>("bassBoost") ?: 0
        session.bass?.run { setStrength(bass.toShort()); enabled = bass > 0 }
        val surround = call.argument<Int>("virtualizer") ?: 0
        session.virtualizer?.run { setStrength(surround.toShort()); enabled = surround > 0 }
        val gain = call.argument<Int>("loudness") ?: 0
        session.loudness?.run { setTargetGain(gain); enabled = gain > 0 }
    }
}
