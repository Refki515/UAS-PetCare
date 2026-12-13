package com.petcare.petcare

import android.content.ActivityNotFoundException
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "petcare/share")
            .setMethodCallHandler { call, result ->
                if (call.method != "shareText") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val text = call.argument<String>("text")
                if (text.isNullOrBlank()) {
                    result.error("empty_text", "No guide text to share.", null)
                    return@setMethodCallHandler
                }

                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, text)
                    putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("subject"))
                }
                try {
                    startActivity(Intent.createChooser(send, null))
                    result.success(null)
                } catch (error: ActivityNotFoundException) {
                    result.error("share_unavailable", error.message, null)
                }
            }
    }
}
