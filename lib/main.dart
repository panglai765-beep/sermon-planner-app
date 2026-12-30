import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'services/notification_service.dart';
import 'services/settings_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  final initialSettings = await SettingsService.instance.load();
  runApp(SermonPlannerApp(initialSettings: initialSettings));
}

class SermonPlannerApp extends StatefulWidget {
  final AppSettings initialSettings;

  const SermonPlannerApp({super.key, required this.initialSettings});

  @override
  State<SermonPlannerApp> createState() => _SermonPlannerAppState();
}

class _SermonPlannerAppState extends State<SermonPlannerApp> {
  late AppSettings _settings;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
  }

  void _updateSettings(AppSettings updated) {
    setState(() => _settings = updated);
    SettingsService.instance.save(updated);
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1E463D);

    return MaterialApp(
      title: 'ဒေသနာမှတ်စု',
      debugShowCheckedModeBanner: false,
      themeMode: _settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.light,
          surface: const Color(0xFFFAF8F5),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seed,
          brightness: Brightness.dark,
        ),
      ),
      home: HomeScreen(
        settings: _settings,
        onSettingsChanged: _updateSettings,
      ),
    );
  }
}
