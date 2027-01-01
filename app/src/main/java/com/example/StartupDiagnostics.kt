package com.example

import android.content.Context
import android.os.Build
import android.os.Process
import android.util.Log
import java.io.File
import java.util.Date
import kotlin.system.exitProcess

/**
 * Small, local-only startup recorder. It stores no account data, tokens, or user content.
 * A fatal exception is preserved until the user copies or clears the recovery report.
 */
object StartupDiagnostics {
    private const val TAG = "SakinahStartup"
    private const val LOG_FILE = "startup-diagnostics.log"
    private const val CRASH_FILE = "last-startup-crash.txt"
    private const val MAX_LOG_BYTES = 128L * 1024L
    private const val MAX_CRASH_CHARS = 12_000

    private val lock = Any()

    @Volatile
    private var appContext: Context? = null

    @Volatile
    private var handlerInstalled = false

    fun install(context: Context) {
        appContext = context.applicationContext
        synchronized(lock) {
            if (handlerInstalled) return
            handlerInstalled = true

            val previous = Thread.getDefaultUncaughtExceptionHandler()
            Thread.setDefaultUncaughtExceptionHandler { thread, error ->
                appContext?.let { safeContext ->
                    recordFatal(
                        safeContext,
                        "Uncaught exception on thread ${thread.name}",
                        error
                    )
                }
                if (previous != null) {
                    previous.uncaughtException(thread, error)
                } else {
                    Process.killProcess(Process.myPid())
                    exitProcess(10)
                }
            }
        }
    }

    fun mark(context: Context, stage: String) {
        val safeStage = sanitize(stage).take(240)
        val line = "${Date()} | INFO | $safeStage"
        Log.i(TAG, safeStage)
        append(context.applicationContext, line)
    }

    fun warning(context: Context, stage: String, error: Throwable? = null) {
        val detail = error?.let {
            " | ${it.javaClass.name}: ${sanitize(it.message.orEmpty())}"
        }.orEmpty()
        val line = "${Date()} | WARN | ${sanitize(stage).take(240)}$detail"
        Log.w(TAG, line, error)
        append(context.applicationContext, line)
    }

    fun recordFatal(context: Context, stage: String, error: Throwable) {
        val app = context.applicationContext
        val safeStage = sanitize(stage).take(240)
        val report = buildString {
            appendLine("سَكِينَة — تقرير تشخيص بدء التشغيل")
            appendLine("وقت التسجيل: ${Date()}")
            appendLine("المرحلة: $safeStage")
            appendLine("الإصدار: ${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})")
            appendLine("الحزمة: ${app.packageName}")
            appendLine("Android: ${Build.VERSION.RELEASE} / API ${Build.VERSION.SDK_INT}")
            appendLine("الجهاز: ${sanitize(Build.MANUFACTURER)} ${sanitize(Build.MODEL)}")
            appendLine("")

            var current: Throwable? = error
            var depth = 0
            while (current != null && depth < 4) {
                appendLine("الاستثناء ${depth + 1}: ${current.javaClass.name}")
                val message = sanitize(current.message.orEmpty())
                if (message.isNotBlank()) appendLine("الرسالة: $message")
                current.stackTrace.take(18).forEach { frame ->
                    appendLine("  at ${sanitize(frame.toString())}")
                }
                appendLine("")
                current = current.cause
                depth++
            }
        }.takeLast(MAX_CRASH_CHARS)

        Log.e(TAG, "Fatal startup error at $safeStage", error)
        append(app, "${Date()} | FATAL | $safeStage | ${error.javaClass.name}: ${sanitize(error.message.orEmpty())}")
        synchronized(lock) {
            runCatching { File(app.filesDir, CRASH_FILE).writeText(report) }
                .onFailure { Log.e(TAG, "Could not persist startup crash report", it) }
        }
    }

    fun readPreviousCrash(context: Context): String? = runCatching {
        File(context.applicationContext.filesDir, CRASH_FILE)
            .takeIf { it.isFile && it.length() > 0L }
            ?.readText()
            ?.takeLast(MAX_CRASH_CHARS)
    }.getOrNull()

    fun clearPreviousCrash(context: Context) {
        runCatching {
            File(context.applicationContext.filesDir, CRASH_FILE).delete()
        }
        mark(context, "Previous crash report cleared")
    }

    private fun append(context: Context, line: String) {
        synchronized(lock) {
            runCatching {
                val file = File(context.filesDir, LOG_FILE)
                if (file.exists() && file.length() > MAX_LOG_BYTES) {
                    val tail = file.readText().takeLast((MAX_LOG_BYTES / 2).toInt())
                    file.writeText(tail)
                }
                file.appendText(line + "\n")
            }.onFailure {
                Log.e(TAG, "Could not append startup diagnostic", it)
            }
        }
    }

    private fun sanitize(value: String): String {
        var safe = value
        safe = safe.replace(
            Regex("(?i)(access[_ -]?token|id[_ -]?token|refresh[_ -]?token|authorization|password|secret|api[_ -]?key)(\\s*[=:]\\s*)[^\\s,;]+"),
            "$1$2[REDACTED]"
        )
        safe = safe.replace(
            Regex("eyJ[A-Za-z0-9_-]{8,}\\.[A-Za-z0-9_-]{8,}\\.[A-Za-z0-9_-]{8,}"),
            "[REDACTED_TOKEN]"
        )
        return safe.replace(Regex("[\\r\\n]+"), " ").take(1_000)
    }
}
