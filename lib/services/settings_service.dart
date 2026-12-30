import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final bool isDarkMode;
  final double pulpitFontSize;
  final bool keepScreenOn;
  final bool alarmEnabled;
  final int alarmHour;
  final int alarmMinute;
  final bool sameDayNotifyEnabled;
  final String googleSheetUrl;
  final String lastSyncAt;

  const AppSettings({
    this.isDarkMode = false,
    this.pulpitFontSize = 20.0,
    this.keepScreenOn = true,
    this.alarmEnabled = true,
    this.alarmHour = 8,
    this.alarmMinute = 0,
    this.sameDayNotifyEnabled = true,
    this.googleSheetUrl = '',
    this.lastSyncAt = '',
  });

  AppSettings copyWith({
    bool? isDarkMode,
    double? pulpitFontSize,
    bool? keepScreenOn,
    bool? alarmEnabled,
    int? alarmHour,
    int? alarmMinute,
    bool? sameDayNotifyEnabled,
    String? googleSheetUrl,
    String? lastSyncAt,
  }) {
    return AppSettings(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      pulpitFontSize: pulpitFontSize ?? this.pulpitFontSize,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      alarmEnabled: alarmEnabled ?? this.alarmEnabled,
      alarmHour: alarmHour ?? this.alarmHour,
      alarmMinute: alarmMinute ?? this.alarmMinute,
      sameDayNotifyEnabled: sameDayNotifyEnabled ?? this.sameDayNotifyEnabled,
      googleSheetUrl: googleSheetUrl ?? this.googleSheetUrl,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }
}

class SettingsService {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings(
      isDarkMode: prefs.getBool('isDarkMode') ?? false,
      pulpitFontSize: prefs.getDouble('pulpitFontSize') ?? 20.0,
      keepScreenOn: prefs.getBool('keepScreenOn') ?? true,
      alarmEnabled: prefs.getBool('alarmEnabled') ?? true,
      alarmHour: prefs.getInt('alarmHour') ?? 8,
      alarmMinute: prefs.getInt('alarmMinute') ?? 0,
      sameDayNotifyEnabled: prefs.getBool('sameDayNotifyEnabled') ?? true,
      googleSheetUrl: prefs.getString('googleSheetUrl') ?? '',
      lastSyncAt: prefs.getString('lastSyncAt') ?? '',
    );
  }

  Future<void> save(AppSettings s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', s.isDarkMode);
    await prefs.setDouble('pulpitFontSize', s.pulpitFontSize);
    await prefs.setBool('keepScreenOn', s.keepScreenOn);
    await prefs.setBool('alarmEnabled', s.alarmEnabled);
    await prefs.setInt('alarmHour', s.alarmHour);
    await prefs.setInt('alarmMinute', s.alarmMinute);
    await prefs.setBool('sameDayNotifyEnabled', s.sameDayNotifyEnabled);
    await prefs.setString('googleSheetUrl', s.googleSheetUrl);
    await prefs.setString('lastSyncAt', s.lastSyncAt);
  }
}
