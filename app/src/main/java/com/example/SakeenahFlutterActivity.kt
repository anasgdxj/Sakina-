package com.example

import android.os.Bundle
import com.aistudio.sakeenah.SakeenahNativePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class SakeenahFlutterActivity : FlutterActivity() {
    private var nativePlugin: SakeenahNativePlugin? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        StartupDiagnostics.mark(applicationContext, "SakeenahFlutterActivity.onCreate entered")
        try {
            super.onCreate(savedInstanceState)
            StartupDiagnostics.mark(applicationContext, "FlutterActivity super.onCreate completed")
        } catch (error: Throwable) {
            StartupDiagnostics.recordFatal(applicationContext, "SakeenahFlutterActivity.onCreate", error)
            throw error
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        StartupDiagnostics.mark(applicationContext, "Flutter engine configuration started")
        try {
            super.configureFlutterEngine(flutterEngine)
            SakeenahNativePlugin().also { plugin ->
                nativePlugin = plugin
                flutterEngine.plugins.add(plugin)
            }
            StartupDiagnostics.mark(applicationContext, "Flutter engine and native plugin configured")
        } catch (error: Throwable) {
            StartupDiagnostics.recordFatal(applicationContext, "Configuring Flutter engine or native plugin", error)
            throw error
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        nativePlugin?.onRequestPermissionsResult(requestCode)
    }
}
