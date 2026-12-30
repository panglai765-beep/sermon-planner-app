import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/models.dart';
import 'settings_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _alarmChannelId = 'sermon_alarm_1day';
  static const _alarmChannelName = 'တရားဟောရန် ၁ ရက်အလို Alarm';
  static const _dayOfChannelId = 'sermon_notify_dayof';
  static const _dayOfChannelName = 'တရားဟောမည့်နေ့ သတိပေးချက်';

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Yangon'));
    } catch (_) {}

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      await androidPlugin.requestExactAlarmsPermission();
    }

    _initialized = true;
  }

  int _stableId(String raw, int salt) {
    var hash = 0;
    for (final code in raw.codeUnits) {
      hash = ((hash * 31) + code) & 0x3FFFFFFF;
    }
    return (hash % 100000000) + salt;
  }

  Future<void> rescheduleAll({
    required List<PreachSchedule> schedules,
    required List<Sermon> sermons,
    required AppSettings settings,
  }) async {
    await init();
    await _plugin.cancelAll();

    if (!settings.alarmEnabled && !settings.sameDayNotifyEnabled) return;

    final sermonMap = {for (final s in sermons) s.id: s};
    final now = tz.TZDateTime.now(tz.local);

    for (final sc in schedules) {
      if (sc.isDeleted || sc.isCompleted) continue;
      final parts = sc.date.split('-');
      if (parts.length != 3) continue;
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y == null || m == null || d == null) continue;

      final sermonTitle = sermonMap[sc.sermonId]?.title ?? 'ဒေသနာ';
      final loc = sc.location.isEmpty ? 'သတ်မှတ်နေရာ' : sc.location;
      final timeLabel = sc.time.isNotEmpty ? ' (${sc.time})' : '';

      if (settings.alarmEnabled) {
        final dayBefore = tz.TZDateTime(
          tz.local,
          y,
          m,
          d,
          settings.alarmHour,
          settings.alarmMinute,
        ).subtract(const Duration(days: 1));

        if (dayBefore.isAfter(now)) {
          await _plugin.zonedSchedule(
            _stableId(sc.id, 100000),
            'မနက်ဖြန် တရားဟောရန် ရှိပါသည်',
            '$sermonTitle · $loc$timeLabel',
            dayBefore,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                _alarmChannelId,
                _alarmChannelName,
                channelDescription: 'ဟောကြားမည့်နေ့မရောက်မီ တစ်ရက်အလို Alarm သတိပေးချက်',
                importance: Importance.max,
                priority: Priority.max,
                audioAttributesUsage: AudioAttributesUsage.alarm,
                playSound: true,
                enableVibration: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }

      if (settings.sameDayNotifyEnabled) {
        final dayOf = tz.TZDateTime(tz.local, y, m, d, 7, 0);
        if (dayOf.isAfter(now)) {
          await _plugin.zonedSchedule(
            _stableId(sc.id, 200000),
            'ယနေ့ တရားဟောရန် ရှိပါသည်',
            '$sermonTitle · $loc$timeLabel',
            dayOf,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                _dayOfChannelId,
                _dayOfChannelName,
                channelDescription: 'ဟောကြားမည့်နေ့ မနက်ပိုင်း သတိပေးချက်',
                importance: Importance.high,
                priority: Priority.high,
                playSound: true,
                enableVibration: true,
              ),
            ),
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        }
      }
    }
  }

  Future<void> showTestAlarm() async {
    await init();
    await _plugin.show(
      999999,
      'စမ်းသပ် Alarm သတိပေးချက်',
      'ဟောကြားမည့်နေ့မရောက်မီ တစ်ရက်အလို Alarm စနစ် ကောင်းမွန်စွာ အလုပ်လုပ်နေပါသည်။',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _alarmChannelId,
          _alarmChannelName,
          channelDescription: 'ဟောကြားမည့်နေ့မရောက်မီ တစ်ရက်အလို Alarm သတိပေးချက်',
          importance: Importance.max,
          priority: Priority.max,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: true,
          enableVibration: true,
        ),
      ),
    );
  }
}
