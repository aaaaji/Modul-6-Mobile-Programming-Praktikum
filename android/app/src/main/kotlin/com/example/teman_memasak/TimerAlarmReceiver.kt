package com.example.teman_memasak

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build

/** Menampilkan notifikasi saat Android mengirimkan alarm timer. */
class TimerAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val extraRecipe = "recipeName"
        private const val notificationChannel = "teman_memasak_timer"
        private const val notificationId = 1703
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    notificationChannel,
                    "Pengingat Timer Memasak",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply { description = "Pemberitahuan saat waktu memasak habis" }
            )
        }

        val openApp = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val clickFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val clickIntent = PendingIntent.getActivity(context, 0, openApp, clickFlags)
        val recipe = intent.getStringExtra(extraRecipe) ?: "Masakanmu"
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, notificationChannel)
        } else {
            Notification.Builder(context)
        }
        builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("⏰ Timer memasak selesai!")
            .setContentText("Waktu untuk $recipe sudah habis.")
            .setAutoCancel(true)
            .setContentIntent(clickIntent)
            .setDefaults(Notification.DEFAULT_SOUND or Notification.DEFAULT_VIBRATE)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            builder.setPriority(Notification.PRIORITY_HIGH)
        }
        manager.notify(notificationId, builder.build())
    }
}
