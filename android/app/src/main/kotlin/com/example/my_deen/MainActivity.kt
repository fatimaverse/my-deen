package com.example.my_deen

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "my_deen/prayer_reminders")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "notificationsEnabled" -> result.success(PrayerAlarms.notificationsEnabled(this))
                        "requestPermission" -> requestReminderPermission(result)
                        "replaceSchedule" -> {
                            val payload = requireNotNull(call.arguments as? List<*>)
                            val plan = payload.map { value ->
                                val item = value as Map<*, *>
                                PrayerAlarm(
                                    (item["id"] as Number).toInt(),
                                    item["label"] as String,
                                    (item["when"] as Number).toLong()
                                )
                            }
                            PrayerAlarms.replace(this, plan)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: RuntimeException) {
                    result.error("REMINDER_ERROR", error.message, null)
                }
            }
    }

    private fun requestReminderPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            if (permissionResult != null) {
                result.error("PERMISSION_PENDING", "Notification permission is already being requested", null)
                return
            }
            permissionResult = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REMINDER_PERMISSION)
        } else {
            result.success(PrayerAlarms.notificationsEnabled(this))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REMINDER_PERMISSION) {
            permissionResult?.success(PrayerAlarms.notificationsEnabled(this))
            permissionResult = null
        }
    }

    private companion object {
        const val REMINDER_PERMISSION = 3241
    }
}
