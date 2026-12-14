package com.example

import com.example.flutter.SakeenahNativePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Flutter UI host. Android-native services remain in the host app and are
 * exposed to Dart through SakeenahNativePlugin.
 */
class FlutterHostActivity : FlutterActivity() {
    private var sakeenahNativePlugin: SakeenahNativePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SakeenahNativePlugin().also { plugin ->
            sakeenahNativePlugin = plugin
            flutterEngine.plugins.add(plugin)
        }
    }

    override fun onPause() {
        sakeenahNativePlugin?.onHostPaused()
        super.onPause()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        sakeenahNativePlugin?.onRequestPermissionsResult(requestCode)
    }
}
