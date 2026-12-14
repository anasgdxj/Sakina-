package com.example

import com.example.bridge.SakeenahNativePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Hosts the Flutter UI inside the existing Sakeenah Android application.
 * Native Android features remain implemented by the Kotlin host through
 * SakeenahNativePlugin and the MethodChannel/EventChannel bridge.
 */
class SakeenahFlutterActivity : FlutterActivity() {
    private var nativePlugin: SakeenahNativePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val plugin = SakeenahNativePlugin()
        nativePlugin = plugin
        flutterEngine.plugins.add(plugin)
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
