package com.example

import android.os.Bundle
import com.example.core.firebase.configureAppCheck
import com.example.flutter.SakeenahNativePlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.plugins.FlutterPlugin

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

        // Add-to-app engines may be supplied without FlutterActivity's normal
        // generated-plugin registration path. Invoke the module registrant
        // explicitly as a safety net; duplicate plugin classes are ignored.
        try {
            val registrant = Class.forName("io.flutter.plugins.GeneratedPluginRegistrant")
            registrant.getMethod("registerWith", FlutterEngine::class.java)
                .invoke(null, flutterEngine)
            android.util.Log.i("Sakeenah", "Generated Flutter plugins registered")
        } catch (error: Throwable) {
            android.util.Log.e("Sakeenah", "Generated Flutter plugin registration failed", error)
        }

        // Verify SharedPreferences is attached to this exact engine. If the
        // generated registrant did not include it, attach the plugin directly.
        try {
            val pluginClass = Class.forName(
                "io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin"
            ).asSubclass(FlutterPlugin::class.java)
            if (!flutterEngine.plugins.has(pluginClass)) {
                flutterEngine.plugins.add(pluginClass.getDeclaredConstructor().newInstance())
            }
            android.util.Log.i(
                "Sakeenah",
                "SharedPreferences plugin attached=${flutterEngine.plugins.has(pluginClass)}"
            )
        } catch (error: Throwable) {
            android.util.Log.e("Sakeenah", "SharedPreferences plugin registration failed", error)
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
