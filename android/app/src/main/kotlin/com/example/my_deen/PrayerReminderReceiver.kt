package com.example.my_deen

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

internal data class PrayerAlarm(val id: Int, val label: String, val time: Long)

internal object PrayerAlarms {
    const val ACTION_REMIND = "com.example.my_deen.PRAYER_REMINDER"
    private const val CHANNEL = "prayer_reminders"
    private const val PREFS = "scheduled_prayer_reminders"
    private const val PLAN = "plan"

    private fun preferences(context: Context) =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun read(context: Context): List<PrayerAlarm> = try {
        val saved = JSONArray(preferences(context).getString(PLAN, "[]"))
        List(saved.length()) { index ->
            val alarm = saved.getJSONObject(index)
            PrayerAlarm(alarm.getInt("id"), alarm.getString("label"), alarm.getLong("when"))
        }
    } catch (error: JSONException) {
        Log.w("MyDeen", "Saved reminder plan is unreadable", error)
        emptyList()
    }

    private fun write(context: Context, plan: List<PrayerAlarm>) {
        val saved = JSONArray()
        plan.forEach { alarm ->
            saved.put(JSONObject().put("id", alarm.id).put("label", alarm.label).put("when", alarm.time))
        }
        check(preferences(context).edit().putString(PLAN, saved.toString()).commit()) {
            "Could not store the prayer reminder plan"
        }
    }

    fun notificationsEnabled(context: Context): Boolean {
        val manager = checkNotNull(context.getSystemService(NotificationManager::class.java))
        if (!manager.areNotificationsEnabled()) return false
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            manager.getNotificationChannel(CHANNEL)?.importance != NotificationManager.IMPORTANCE_NONE
    }

    fun replace(context: Context, requested: List<PrayerAlarm>) {
        val previous = read(context)
        val now = System.currentTimeMillis()
        val plan = requested.filter { it.time > now }.distinctBy { it.id }
        write(context, plan)
        val alarmManager = checkNotNull(context.getSystemService(AlarmManager::class.java))
        val currentIds = plan.map { it.id }.toSet()
        previous.filterNot { it.id in currentIds }.forEach { alarm ->
            pendingIntent(context, alarm, PendingIntent.FLAG_NO_CREATE)?.let {
                alarmManager.cancel(it)
                it.cancel()
            }
        }
        for (alarm in plan) {
            val intent = checkNotNull(pendingIntent(context, alarm, PendingIntent.FLAG_UPDATE_CURRENT))
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alarm.time, intent)
        }
    }

    private fun pendingIntent(context: Context, alarm: PrayerAlarm, flags: Int): PendingIntent? =
        PendingIntent.getBroadcast(
            context,
            alarm.id,
            Intent(context, PrayerReminderReceiver::class.java)
                .setAction(ACTION_REMIND)
                .putExtra("id", alarm.id)
                .putExtra("when", alarm.time),
            flags or PendingIntent.FLAG_IMMUTABLE
        )

    fun deliver(context: Context, intent: Intent) {
        val id = intent.getIntExtra("id", Int.MIN_VALUE)
        val time = intent.getLongExtra("when", 0)
        if (time > System.currentTimeMillis()) return
        val saved = read(context)
        val alarm = saved.firstOrNull { it.id == id && it.time == time } ?: return
        write(context, saved.filterNot { it.id == id })
        if (!notificationsEnabled(context)) return

        val manager = checkNotNull(context.getSystemService(NotificationManager::class.java))
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Prayer reminders", NotificationManager.IMPORTANCE_DEFAULT)
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setDefaults(Notification.DEFAULT_SOUND)
        }
        val launch = PendingIntent.getActivity(
            context, 0,
            Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        manager.notify(id, builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("${alarm.label} prayer")
            .setContentText("Scheduled prayer reminder from My Deen")
            .setContentIntent(launch)
            .setAutoCancel(true)
            .build())
    }
}

class PrayerReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            when (intent.action) {
                PrayerAlarms.ACTION_REMIND -> PrayerAlarms.deliver(context, intent)
                Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED ->
                    PrayerAlarms.replace(context, PrayerAlarms.read(context))
            }
        } catch (error: RuntimeException) {
            Log.e("MyDeen", "Could not handle prayer reminder", error)
        }
    }
}
