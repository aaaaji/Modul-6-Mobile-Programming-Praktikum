import 'package:flutter/services.dart';

/// Penghubung ke AlarmManager Android agar timer tetap memberi notifikasi
/// saat aplikasi berada di latar belakang. Pada platform selain Android,
/// timer tetap bekerja di Flutter tanpa notifikasi sistem.
class TimerNotificationService {
  TimerNotificationService._();

  static const MethodChannel _channel = MethodChannel('teman_memasak/timer');

  static Future<bool> schedule({
    required DateTime deadline,
    required String recipeName,
  }) async {
    try {
      return await _channel.invokeMethod<bool>('scheduleTimer', {
            'triggerAtMillis': deadline.millisecondsSinceEpoch,
            'recipeName': recipeName,
          }) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  static Future<void> cancel() async {
    try {
      await _channel.invokeMethod<void>('cancelTimer');
    } on MissingPluginException {
      // Tidak ada implementasi native pada platform ini.
    } on PlatformException {
      // Timer Flutter tetap dapat berjalan sekalipun notifikasi gagal dibatalkan.
    }
  }
}
