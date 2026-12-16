package io.bsoft.bmusic.android

import android.content.Context
import android.os.Build
import java.io.File
import java.time.Instant

private const val MAX_LENGTH = 32_000

/**
 * Saves a crash of the native code where the app's CrashReporter (crash_reporter.dart) keeps
 * its reports. Nothing is sent anywhere.
 */
internal object CrashSaver {
    private var installed = false

    fun install(context: Context) {
        if (installed) return
        installed = true
        val file = File(context.filesDir, "last_crash.txt")
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            runCatching {
                val version = context.packageManager.getPackageInfo(context.packageName, 0).versionName
                val report = """
                    |BMusic crash report
                    |Time: ${Instant.now()}
                    |App: $version (Android)
                    |Device: ${Build.MANUFACTURER} ${Build.MODEL}
                    |System: Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})
                    |Thread: ${thread.name}
                    |
                    |${error.stackTraceToString()}
                """.trimMargin()
                file.writeText(report.take(MAX_LENGTH))
            }
            // Android then ends the app as usual.
            previous?.uncaughtException(thread, error)
        }
    }
}
