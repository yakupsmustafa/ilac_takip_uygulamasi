import 'package:flutter/foundation.dart';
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

  static const String channelId = 'hikmet_medication_channel';
  static const String channelName = 'İlaç ve Sağlık Hatırlatıcıları';
  static const String channelDescription =
      'İnternetsiz çalışan yüksek öncelikli zamanlanmış yerel hatırlatmalar';

  bool _isInitialized = false;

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
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
        await androidImplementation.requestExactAlarmsPermission();
      }
    } catch (_) {}

    _isInitialized = true;
  }

  /// İlaç için günlük tekrarlayan tam zamanında yerel bildirim planla
  Future<void> scheduleMedicationNotification(MedicationReminder reminder) async {
    if (kIsWeb) return;
    try {
      final int notificationId = reminder.id.hashCode.abs() % 100000;
      final tz.TZDateTime scheduledDate = _nextInstanceOfTime(reminder.hour, reminder.minute);

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        fullScreenIntent: true,
        styleInformation: BigTextStyleInformation(''),
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      await _notificationsPlugin.zonedSchedule(
        notificationId,
        'İlaç Vakti: ${reminder.name}',
        'Doz: ${reminder.dosage} (${reminder.mealRelation}). Lütfen ilacınızı almayı unutmayınız.',
        scheduledDate,
        notificationDetails,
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
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
      );

      const NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
      );

      await _notificationsPlugin.show(
        999,
        title,
        body,
        notificationDetails,
      );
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

