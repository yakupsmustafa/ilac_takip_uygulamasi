package com.example.its

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "its/dose_signal")
            .setMethodCallHandler { call, result ->
                if (call.method == "watch") {
                    if (Build.VERSION.SDK_INT < 26) {
                        result.success(false)
                    } else try {
                        startForegroundService(Intent(this, PlanService::class.java)
                            .putExtra("family", call.argument<String>("family"))
                            .putExtra("uid", call.argument<String>("uid")))
                        result.success(true)
                    } catch (error: RuntimeException) {
                        result.error("plan_watch", error.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
