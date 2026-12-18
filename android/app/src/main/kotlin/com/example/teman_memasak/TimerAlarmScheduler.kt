package com.example.teman_memasak

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

/** Satu alarm aktif: timer baru akan menggantikan alarm sebelumnya. */
object TimerAlarmScheduler {
    private const val requestCode = 1702

    private fun pendingIntent(context: Context, flags: Int): PendingIntent? {
        val intent = Intent(context, TimerAlarmReceiver::class.java)
        val safetyFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE
        } else {
            0
        }
        return PendingIntent.getBroadcast(context, requestCode, intent, flags or safetyFlags)
    }

    fun schedule(context: Context, deadlineMillis: Long, recipe: String) {
        cancel(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, TimerAlarmReceiver::class.java)
            .putExtra(TimerAlarmReceiver.extraRecipe, recipe)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val alarmIntent = PendingIntent.getBroadcast(context, requestCode, intent, flags)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            // Tak memerlukan izin alarm presisi. Pada mode hemat daya,
            // sistem dapat menunda notifikasi sedikit.
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, deadlineMillis, alarmIntent)
        } else {
            alarmManager.set(AlarmManager.RTC_WAKEUP, deadlineMillis, alarmIntent)
        }
    }

    fun cancel(context: Context) {
        val alarmIntent = pendingIntent(context, PendingIntent.FLAG_NO_CREATE) ?: return
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(alarmIntent)
        alarmIntent.cancel()
    }
}
