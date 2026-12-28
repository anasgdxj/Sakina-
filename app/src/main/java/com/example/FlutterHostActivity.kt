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

        // The host embeds a generated Flutter module. Register the module's
        // SharedPreferences plugin explicitly when FlutterActivity's generated
        // registrant has not already done so. Reflection avoids a compile-time
        // dependency on the plugin's implementation package in the host module.
        val preferencesPluginClass = try {
            Class.forName("io.flutter.plugins.sharedpreferences.SharedPreferencesPlugin")
        } catch (error: ClassNotFoundException) {
            android.util.Log.e("Sakeenah", "SharedPreferences plugin is missing from the embedded Flutter module", error)
            null
        }
        @Suppress("UNCHECKED_CAST")
        val typedPluginClass = preferencesPluginClass as? Class<out FlutterPlugin>
        if (typedPluginClass != null && !flutterEngine.plugins.has(typedPluginClass)) {
            val plugin = typedPluginClass.getDeclaredConstructor().newInstance()
            flutterEngine.plugins.add(plugin)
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
