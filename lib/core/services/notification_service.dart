import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../features/pantry/models/pantry_item.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();

  static const _channelId = 'pantry_expiry';
  static const _channelName = 'Рок на траење';
  static const _channelDesc = 'Потсетувања за производи со блиски рокови';

  static const _idExpiringSoon = 1;
  static const _idExpired = 2;
  static const _idDailyReminder = 3;

  Future<void> initialize() async {
    tz.initializeTimeZones();
    _setLocalTimezone();

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: darwin),
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  void _setLocalTimezone() {
    try {
      final offsetHours = DateTime.now().timeZoneOffset.inHours;
      final tzName = offsetHours == 0
          ? 'UTC'
          : offsetHours > 0
              ? 'Etc/GMT-$offsetHours'
              : 'Etc/GMT+${-offsetHours}';
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
    }
  }

  AndroidNotificationDetails get _androidDetails =>
      const AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

  NotificationDetails get _details =>
      NotificationDetails(android: _androidDetails);

  Future<void> scheduleExpiryNotifications(List<PantryItem> items) async {
    await _plugin.cancel(_idExpiringSoon);
    await _plugin.cancel(_idExpired);
    await _plugin.cancel(_idDailyReminder);

    final expiringSoon =
        items.where((i) => i.expiresSoon && !i.isExpired).toList();
    final expired = items.where((i) => i.isExpired).toList();

    if (expiringSoon.isNotEmpty) {
      final names = expiringSoon.take(3).map((i) => i.name).join(', ');
      final extra =
          expiringSoon.length > 3 ? ' и уште ${expiringSoon.length - 3}' : '';
      await _plugin.show(
        _idExpiringSoon,
        '⚠️ Истекуваат наскоро',
        '$names$extra',
        _details,
      );
    }

    if (expired.isNotEmpty) {
      final names = expired.take(3).map((i) => i.name).join(', ');
      final extra =
          expired.length > 3 ? ' и уште ${expired.length - 3}' : '';
      await _plugin.show(
        _idExpired,
        '🚨 Истечени производи',
        '$names$extra — провери го шпајзот',
        _details,
      );
    }

    final parts = <String>[];
    if (expired.isNotEmpty) parts.add('${expired.length} истечени');
    if (expiringSoon.isNotEmpty) parts.add('${expiringSoon.length} истекуваат наскоро');

    await _plugin.show(
      _idDailyReminder,
      '🧺 Провери го шпајзот',
      parts.isNotEmpty ? parts.join(', ') : 'Шпајзот е во ред 🎉',
      _details,
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
