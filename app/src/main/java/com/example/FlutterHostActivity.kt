package com.example

import android.os.Bundle
import com.example.core.firebase.configureAppCheck
import com.example.flutter.SakeenahNativePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin

/**
 * Flutter UI host. Android-native services remain in the host app and are
 * exposed to Dart through SakeenahNativePlugin.
 */
class FlutterHostActivity : FlutterActivity() {
    private var sakeenahNativePlugin: SakeenahNativePlugin? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // The Flutter host is the launcher activity; initialize Firebase App Check here,
        // not only in the legacy Compose activity.
        configureAppCheck(this, intent)
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Some add-to-app release configurations have not exposed the generated
        // SharedPreferences registration to the host engine. Ensure the Pigeon
        // channel is installed exactly once before Dart restores observatory settings.
        if (!flutterEngine.plugins.has(SharedPreferencesPlugin::class.java)) {
            flutterEngine.plugins.add(SharedPreferencesPlugin())
        }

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
