package com.kathiravan.kathiravan

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import java.util.UUID

private const val CHANNEL = "task_reminders"

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.data?.schemeSpecificPart ?: return
        val token = intent.getStringExtra("token") ?: return
        val title = intent.getStringExtra("title") ?: return
        Reminders(context).show(id, token, title)
    }
}

internal class Reminders(private val context: Context) {
    private val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
    private val notifications = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    private val registry = context.getSharedPreferences(CHANNEL, Context.MODE_PRIVATE)

    private fun enabled(): Boolean {
        if (Build.VERSION.SDK_INT >= 33 && context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return false
        if (Build.VERSION.SDK_INT >= 24 && !notifications.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 26) {
            notifications.createNotificationChannel(
                NotificationChannel(CHANNEL, "Task reminders", NotificationManager.IMPORTANCE_DEFAULT)
            )
            val channel = notifications.getNotificationChannel(CHANNEL) ?: return false
            return channel.importance != NotificationManager.IMPORTANCE_NONE
        }
        return true
    }

    // Intent extras do not participate in PendingIntent identity. Use the full task ID.
    private fun intent(id: String) = Intent(context, ReminderReceiver::class.java)
        .setData(Uri.fromParts("reminder", id, null))

    fun schedule(id: String, title: String, time: Long): Boolean {
        if (id.isBlank() || title.isBlank() || time <= System.currentTimeMillis()) return false
        try {
            if (!enabled()) return false
            val token = UUID.randomUUID().toString()
            val operation = PendingIntent.getBroadcast(
                context, 0, intent(id).putExtra("token", token).putExtra("title", title),
                PendingIntent.FLAG_CANCEL_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            notifications.cancel(id, 0)
            registry.edit().putString(id, token).apply()
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, time, operation)
            return true
        } catch (_: RuntimeException) {
            return false
        }
    }

    fun cancel(id: String) {
        registry.edit().remove(id).apply()
        remove(id)
    }

    fun clear() {
        val ids = registry.all.keys
        registry.edit().clear().apply()
        ids.forEach(::remove)
    }

    private fun remove(id: String) {
        PendingIntent.getBroadcast(
            context, 0, intent(id), PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
        )?.let {
            alarms.cancel(it)
            it.cancel()
        }
        notifications.cancel(id, 0)
    }

    @Suppress("DEPRECATION")
    fun show(id: String, token: String, title: String) {
        // Reject broadcasts already in flight at cancellation, logout or replacement.
        if (registry.getString(id, null) != token) return
        // Keep the ID for logout even after the one-shot alarm has fired.
        registry.edit().putString(id, "").apply()
        if (!enabled()) return
        val open = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
            else Notification.Builder(context).setDefaults(Notification.DEFAULT_ALL)
        val notification = builder.setSmallIcon(R.drawable.ic_reminder)
            .setContentTitle(context.applicationInfo.loadLabel(context.packageManager))
            .setContentText(title)
            .setStyle(Notification.BigTextStyle().bigText(title))
            .setCategory(Notification.CATEGORY_REMINDER)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            notifications.notify(id, 0, notification)
        } catch (_: SecurityException) {
            // Permission can be revoked between the check and notification delivery.
        }
    }
}
