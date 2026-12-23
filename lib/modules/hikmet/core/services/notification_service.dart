import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../models/medication_reminder.dart';

/// Yerel Bildirim Servisi (flutter_local_notifications)
/// İnternet bağlantısı gerektirmez! Bildirimler tamamen cihazın yerel saat ve alarm servisiyle çalışır.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Android saklanan kanalların ses ve titreşim ayarlarını değiştirmez.
  static const String channelId = 'ilac_dostum_alarm_v2';
  static const String channelName = 'İlaç saati alarmları';
  static const String channelDescription =
      'İnternetsiz çalışan yüksek öncelikli zamanlanmış yerel hatırlatmalar';

  bool _isInitialized = false;
  Future<void> _sync = Future.value();
  static const _payload = 'firebase-dose';
  static const _doseSignal = MethodChannel('its/dose_signal');

  static final alarmDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.private,
      fullScreenIntent: true,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound(
        'ilac_dostum_hatirlatma',
      ),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      vibrationPattern: Int64List.fromList([
        0,
        550,
        300,
        550,
        940,
        550,
        300,
        550,
        940,
        550,
        300,
        550,
      ]),
    ),
  );

  // Günlük akıştan yalnızca bugünün ileri saatleri için tek alarm kur.
  static bool shouldSchedule(MedicationReminder dose, DateTime now) =>
      dose.isPending &&
      !dose.isExpired &&
      DateTime(
        now.year,
        now.month,
        now.day,
        dose.hour,
        dose.minute,
      ).isAfter(now);

  Future<void> syncToday(
    List<MedicationReminder> doses, {
    required String family,
    required String uid,
  }) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return Future.value();
    }
    final today = DateTime.now();
    final job = _sync.then((_) async {
      // Uygulama kapalıyken tüm dozlar kaldırılmış olabilir.
      await initialize();
      final pending = await _notificationsPlugin.pendingNotificationRequests();
      for (final request in pending.where((r) => r.payload == _payload)) {
        await _notificationsPlugin.cancel(request.id);
      }
      final android = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()!;
      if (await android.areNotificationsEnabled() != true ||
          await android.canScheduleExactNotifications() != true) {
        throw StateError('Bildirim veya alarm izni yok.');
      }
      if (await _doseSignal.invokeMethod<bool>('watch', {
            'family': family,
            'uid': uid,
          }) ==
          true) {
        return;
      }
      final scheduledMinutes = <int>{};
      for (final dose in doses) {
        final at = DateTime(
          today.year,
          today.month,
          today.day,
          dose.hour,
          dose.minute,
        );
        if (!shouldSchedule(dose, today) || !at.isAfter(DateTime.now())) {
          continue;
        }
        final minute = dose.hour * 60 + dose.minute;
        if (!scheduledMinutes.add(minute)) continue;
        await _notificationsPlugin.zonedSchedule(
          100000 + minute,
          'İlaç saati · ${dose.formattedTime}',
          'İlaç planınızı görmek için dokunun.',
          tz.TZDateTime.from(at, tz.UTC),
          alarmDetails,
          payload: _payload,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    });
    // Hata çağırana döner, sıradaki güncelleme yine de çalışabilir.
    _sync = job.catchError((Object _) {});
    return job;
  }

  /// Bildirim servisini ve saat dilimini başlat
  Future<void> initialize() async {
    if (_isInitialized) return;
    if (kIsWeb) {
      _isInitialized = true;
      return;
    }

    try {
      tz.initializeTimeZones();

      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {},
      );

      final androidImplementation = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidImplementation != null) {
        final details = alarmDetails.android!;
        await androidImplementation.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            channelName,
            description: channelDescription,
            importance: details.importance,
            sound: details.sound,
            audioAttributesUsage: details.audioAttributesUsage,
            vibrationPattern: details.vibrationPattern,
          ),
        );
        await androidImplementation.requestNotificationsPermission();
        await androidImplementation.requestExactAlarmsPermission();
      }
    } catch (error) {
      debugPrint('Bildirim servisi başlatılamadı: ${error.runtimeType}');
      rethrow;
    }

    _isInitialized = true;
  }

  /// İlaç için günlük tekrarlayan tam zamanında yerel bildirim planla
  Future<void> scheduleMedicationNotification(
    MedicationReminder reminder,
  ) async {
    if (kIsWeb) return;
    try {
      final int notificationId = reminder.id.hashCode.abs() % 100000;
      final tz.TZDateTime scheduledDate = _nextInstanceOfTime(
        reminder.hour,
        reminder.minute,
      );

      await _notificationsPlugin.zonedSchedule(
        notificationId,
        'İlaç Vakti: ${reminder.name}',
        'Doz: ${reminder.dosage} (${reminder.mealRelation}). Lütfen ilacınızı almayı unutmayınız.',
        scheduledDate,
        alarmDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {}
  }

  /// Zamanlanmış bir bildirimi iptal et
  Future<void> cancelNotification(String reminderId) async {
    if (kIsWeb) return;
    try {
      final int notificationId = reminderId.hashCode.abs() % 100000;
      await _notificationsPlugin.cancel(notificationId);
    } catch (_) {}
  }

  /// Test amaçlı anlık yüksek sesli bildirim gönder
  Future<void> showInstantTestNotification({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    try {
      await _notificationsPlugin.show(999, title, body, alarmDetails);
    } catch (_) {}
  }

  /// Belirtilen saat ve dakikadaki bir sonraki zamanı hesaplar
  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Eğer belirtilen saat bugün geçmişse, yarın aynı saate planla
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
