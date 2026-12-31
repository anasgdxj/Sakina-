package com.example

import com.aistudio.sakeenah.SakeenahNativePlugin
import com.aistudio.sakeenah.SakinahFloatingOverlayService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class SakeenahFlutterActivity : FlutterActivity() {
    private var nativePlugin: SakeenahNativePlugin? = null

    override fun onStart() {
        super.onStart()
        SakinahFloatingOverlayService.setHostVisible(this, true)
    }

    override fun onStop() {
        SakinahFloatingOverlayService.setHostVisible(this, false)
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SakeenahNativePlugin().also { plugin ->
            nativePlugin = plugin
            flutterEngine.plugins.add(plugin)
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
