package com.example.teman_memasak

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Menjadwalkan notifikasi timer melalui platform channel Flutter. */
class MainActivity : FlutterActivity() {
    private val channelName = "teman_memasak/timer"
    private val permissionRequestCode = 1701
    private var pendingResult: MethodChannel.Result? = null
    private var pendingDeadline: Long? = null
    private var pendingRecipe: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleTimer" -> {
                        val deadline = call.argument<Number>("triggerAtMillis")?.toLong()
                        val recipe = call.argument<String>("recipeName") ?: "Masakanmu"
                        if (deadline == null || deadline <= System.currentTimeMillis()) {
                            result.error("INVALID_TIME", "Waktu timer harus di masa depan", null)
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
                        ) {
                            // Hanya minta izin saat pengguna menekan Mulai Timer.
                            // Jawaban channel ditunda sampai dialog izin ditutup.
                            pendingResult?.success(false)
                            pendingResult = result
                            pendingDeadline = deadline
                            pendingRecipe = recipe
                            requestPermissions(
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                permissionRequestCode
                            )
                        } else {
                            TimerAlarmScheduler.schedule(this, deadline, recipe)
                            result.success(true)
                        }
                    }
                    "cancelTimer" -> {
                        // Menghindari alarm tersisa bila pengguna membatalkan
                        // ketika dialog izin masih terbuka.
                        pendingResult?.success(false)
                        pendingResult = null
                        pendingDeadline = null
                        pendingRecipe = null
                        TimerAlarmScheduler.cancel(this)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != permissionRequestCode) return
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        if (granted && pendingDeadline != null && pendingDeadline!! > System.currentTimeMillis()) {
            TimerAlarmScheduler.schedule(this, pendingDeadline!!, pendingRecipe ?: "Masakanmu")
            pendingResult?.success(true)
        } else {
            pendingResult?.success(false)
        }
        pendingResult = null
        pendingDeadline = null
        pendingRecipe = null
    }
}
