package com.kathiravan.kathiravan

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val reminders by lazy { Reminders(applicationContext) }
    private val waiting = mutableMapOf<String, (Boolean) -> Unit>()
    private var requesting = false
    private val permissionRequest = 4103

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.kathiravan.kathiravan/reminders")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleReminder" -> {
                        val id = call.argument<String>("id")!!
                        val title = call.argument<String>("title")!!
                        val time = call.argument<Number>("time")!!.toLong()
                        waiting.remove(id)?.invoke(false)
                        waiting[id] = { granted ->
                            result.success(granted && reminders.schedule(id, title, time))
                        }
                        checkPermission()
                    }
                    "cancelReminder" -> {
                        val id = call.arguments as String
                        waiting.remove(id)?.invoke(false)
                        reminders.cancel(id)
                        result.success(null)
                    }
                    "clearReminders" -> {
                        finishWaiting(false)
                        reminders.clear()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun checkPermission() {
        if (requesting) return
        if (Build.VERSION.SDK_INT < 33 || checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            finishWaiting(true)
            return
        }
        requesting = true
        try {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), permissionRequest)
        } catch (_: RuntimeException) {
            requesting = false
            finishWaiting(false)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permissionRequest) {
            requesting = false
            finishWaiting(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        }
    }

    private fun finishWaiting(granted: Boolean) {
        waiting.values.forEach { it(granted) }
        waiting.clear()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        finishWaiting(false)
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
