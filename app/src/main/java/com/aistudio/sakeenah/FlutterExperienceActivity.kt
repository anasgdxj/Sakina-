package com.aistudio.sakeenah

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Secondary Flutter surface hosted by the existing Kotlin Android application.
 * The Kotlin Compose MainActivity remains the launcher while the migration is verified.
 */
class FlutterExperienceActivity : FlutterActivity() {
    private val nativePlugin = SakeenahNativePlugin()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(nativePlugin)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        nativePlugin.onRequestPermissionsResult(requestCode)
    }
}
