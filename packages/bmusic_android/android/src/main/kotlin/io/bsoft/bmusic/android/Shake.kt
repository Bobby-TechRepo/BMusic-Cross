package io.bsoft.bmusic.android

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.SystemClock
import kotlin.math.sqrt

/** Reports shakes while [enabled]; the sensor is off otherwise, to save the battery. */
internal class ShakeListener(context: Context, private val onShake: () -> Unit) : SensorEventListener {
    private val manager = context.getSystemService(SensorManager::class.java)
    private val detector = ShakeDetector()

    var enabled = false
        set(value) {
            if (value == field) return
            field = value
            val sensor = manager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            if (value && sensor != null) {
                manager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
            } else {
                manager?.unregisterListener(this)
            }
        }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        if (detector.onSample(x, y, z, SystemClock.elapsedRealtime())) onShake()
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}

/**
 * Recognises a deliberate shake from accelerometer samples: [shakesNeeded] jolts stronger than
 * [thresholdG] within [windowMs]. After a shake it ignores input for [cooldownMs], so one
 * vigorous shake skips one song, not three. Pure logic; feed it from a SensorEventListener.
 */
internal class ShakeDetector(
    private val thresholdG: Float = 2.7f,
    private val windowMs: Long = 600L,
    private val shakesNeeded: Int = 2,
    private val cooldownMs: Long = 1_500L,
) {
    private var firstJoltAt = Long.MIN_VALUE
    private var lastJoltAt = Long.MIN_VALUE
    private var jolts = 0
    private var lastShakeAt = Long.MIN_VALUE

    /** Returns true exactly when a shake completes. Values are in m/s², time in ms. */
    fun onSample(x: Float, y: Float, z: Float, timeMs: Long): Boolean {
        if (lastShakeAt != Long.MIN_VALUE && timeMs - lastShakeAt < cooldownMs) return false
        val gForce = sqrt(x * x + y * y + z * z) / GRAVITY
        if (gForce < thresholdG) return false
        // One physical jolt produces several samples; count it once.
        if (lastJoltAt != Long.MIN_VALUE && timeMs - lastJoltAt < MIN_JOLT_GAP_MS) return false
        lastJoltAt = timeMs

        if (jolts == 0 || timeMs - firstJoltAt > windowMs) {
            firstJoltAt = timeMs
            jolts = 1
        } else {
            jolts++
        }
        if (jolts >= shakesNeeded) {
            jolts = 0
            lastShakeAt = timeMs
            return true
        }
        return false
    }

    private companion object {
        const val GRAVITY = 9.80665f
        const val MIN_JOLT_GAP_MS = 120L
    }
}
