import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../model/care_schedule.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  final _opened = StreamController<String>.broadcast();
  final Set<String> _openedPayloads = {};

  Stream<String> get opened => _opened.stream;

  void _recordOpen(String? payload) {
    if (payload == null) return;
    _openedPayloads.add(payload);
    _opened.add(payload);
  }

  Future<Set<String>> displayedNotifications(String uid) async {
    final prefix = 'petcare:$uid:';
    final evidence = {..._openedPayloads};
    if (_initialized &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      try {
        final active = await _plugin.getActiveNotifications();
        evidence.addAll(
          active
              .where((notification) => notification.channelId == channelId)
              .map((notification) => notification.groupKey)
              .whereType<String>(),
        );
      } catch (e) {
        debugPrint('PetCare: Tidak bisa membaca notifikasi aktif ($e).');
      }
    }
    return evidence
        .where((payload) => payload.startsWith(prefix))
        .map((payload) => payload.substring(prefix.length))
        .toSet();
  }

  static const String channelId = 'petcare_care_reminders';
  static const String channelName = 'Pengingat Perawatan PetCare';
  static const String channelDescription =
      'Notifikasi alarm dan suara pengingat jadwal perawatan hewan peliharaan.';

  /// Inisialisasi awal saat aplikasi dijalankan
  Future<void> init() async {
    if (_initialized) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      // Inisialisasi basis data zona waktu
      tz.initializeTimeZones();

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (response) {
          _recordOpen(response.payload);
        },
      );

      // Buat notification channel di Android
      final androidPlugin = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );
        // Minta izin Android 13+ (POST_NOTIFICATIONS)
        await androidPlugin.requestNotificationsPermission();
      }
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _recordOpen(launch?.notificationResponse?.payload);
      }

      _initialized = true;
      debugPrint('PetCare: NotificationService berhasil diinisialisasi.');
    } catch (e) {
      debugPrint('PetCare: Gagal inisialisasi NotificationService ($e)');
    }
  }

  /// Mendaftarkan notifikasi alarm tepat pada waktu yang dijadwalkan
  Future<bool> scheduleCareNotification(
    CareSchedule schedule, {
    required String uid,
    required String eventId,
  }) async {
    if (!schedule.reminderEnabled) return false;

    await init();
    if (!_initialized) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await android?.areNotificationsEnabled() == false) return false;
      final now = DateTime.now();
      if (!schedule.scheduledAt.isAfter(now)) {
        debugPrint(
          'PetCare: Jadwal sudah lewat, notifikasi tidak didaftarkan.',
        );
        return false;
      }

      final scheduledTz = tz.TZDateTime.from(schedule.scheduledAt, tz.local);
      final notificationId = _idForSchedule(uid, schedule.id);
      final payload = 'petcare:$uid:$eventId';

      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        groupKey: payload,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      final exact = await android?.canScheduleExactNotifications() ?? false;
      await _plugin.zonedSchedule(
        notificationId,
        '🐾 Pengingat PetCare: ${schedule.petName}',
        'Waktunya ${schedule.activity.toLowerCase()} untuk ${schedule.petName}!',
        scheduledTz,
        notificationDetails,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload,
      );

      debugPrint(
        'PetCare: Berhasil menjadwalkan notifikasi untuk ${schedule.petName} pada $scheduledTz',
      );
      return true;
    } catch (e) {
      debugPrint('PetCare: Gagal menjadwalkan notifikasi lokal ($e)');
      return false;
    }
  }

  /// Membatalkan notifikasi (jika jadwal dihapus atau sudah selesai)
  Future<void> cancelCareNotification(String uid, String scheduleId) async {
    if (!_initialized) return;
    try {
      final id = _idForSchedule(uid, scheduleId);
      await _plugin.cancel(id);
      debugPrint('PetCare: Notifikasi untuk $scheduleId dibatalkan.');
    } catch (e) {
      debugPrint('PetCare: Gagal membatalkan notifikasi ($e)');
    }
  }

  /// Menampilkan notifikasi instan (sangat berguna untuk demo di depan dosen)
  Future<bool> showInstantNotification({
    required String petName,
    required String activity,
    required String uid,
    required String eventId,
  }) async {
    await init();
    if (!_initialized) return false;
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (await android?.areNotificationsEnabled() == false) return false;
      final payload = 'petcare:$uid:$eventId';
      final androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        icon: '@mipmap/ic_launcher',
        groupKey: payload,
      );

      final notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(sound: 'default'),
      );

      await _plugin.show(
        _idForSchedule(uid, eventId),
        '🐾 Pengingat PetCare: $petName',
        'Waktunya ${activity.toLowerCase()} untuk $petName kesayanganmu!',
        notificationDetails,
        payload: payload,
      );
      return true;
    } catch (e) {
      debugPrint('PetCare: Gagal memunculkan notifikasi instan ($e)');
      return false;
    }
  }

  int _idForSchedule(String uid, String scheduleId) {
    var id = 0;
    for (final code in '$uid/$scheduleId'.codeUnits) {
      id = (id * 31 + code) & 0x7fffffff;
    }
    return id;
  }
}
