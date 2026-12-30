import 'package:flutter/material.dart';
import '../services/settings_service.dart';

class AppDrawer extends StatefulWidget {
  final AppSettings settings;
  final int sermonCount;
  final int upcomingCount;
  final int completedCount;
  final bool isSyncing;
  final ValueChanged<AppSettings> onUpdateSettings;
  final VoidCallback onManageCategories;
  final VoidCallback onTestAlarm;
  final VoidCallback onSyncTwoWay;
  final VoidCallback onPushSheet;
  final VoidCallback onPullSheet;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;

  const AppDrawer({
    super.key,
    required this.settings,
    required this.sermonCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.isSyncing,
    required this.onUpdateSettings,
    required this.onManageCategories,
    required this.onTestAlarm,
    required this.onSyncTwoWay,
    required this.onPushSheet,
    required this.onPullSheet,
    required this.onExportJson,
    required this.onImportJson,
  });

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> {
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: widget.settings.googleSheetUrl);
  }

  @override
  void didUpdateWidget(covariant AppDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.settings.googleSheetUrl != widget.settings.googleSheetUrl &&
        _urlCtrl.text != widget.settings.googleSheetUrl) {
      _urlCtrl.text = widget.settings.googleSheetUrl;
    }
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAlarmTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: widget.settings.alarmHour,
        minute: widget.settings.alarmMinute,
      ),
    );
    if (picked != null) {
      widget.onUpdateSettings(
        widget.settings.copyWith(alarmHour: picked.hour, alarmMinute: picked.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.settings;
    final alarmTimeStr =
        '${s.alarmHour.toString().padLeft(2, '0')}:${s.alarmMinute.toString().padLeft(2, '0')}';

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              decoration: BoxDecoration(color: theme.colorScheme.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, color: Colors.white, size: 28),
                      const SizedBox(width: 10),
                      Text(
                        'ဒေသနာမှတ်စု',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _statPill('ဒေသနာ', widget.sermonCount),
                      _statPill('ဟောရန်', widget.upcomingCount),
                      _statPill('ဟောပြီး', widget.completedCount),
                    ],
                  ),
                ],
              ),
            ),

            ListTile(
              leading: const Icon(Icons.folder_copy_outlined),
              title: const Text('အမျိုးအစားနှင့် အခွဲများ စီမံရန်'),
              subtitle: const Text('တနင်္ဂနွေဝတ်ပြုအခွဲများ ထပ်ထည့်နိုင်သည်',
                  style: TextStyle(fontSize: 11)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).pop();
                widget.onManageCategories();
              },
            ),
            const Divider(height: 1),

            _sectionHeader(context, 'Alarm နှင့် သတိပေးချက်'),
            SwitchListTile(
              secondary: const Icon(Icons.alarm),
              title: const Text('၁ ရက်အလို Alarm'),
              subtitle: Text('ဟောမည့်နေ့မရောက်မီ ၁ ရက်အလို $alarmTimeStr တွင်'),
              value: s.alarmEnabled,
              onChanged: (v) => widget.onUpdateSettings(s.copyWith(alarmEnabled: v)),
            ),
            if (s.alarmEnabled)
              ListTile(
                leading: const Icon(Icons.access_time),
                title: const Text('၁ ရက်အလို Alarm အချိန်'),
                trailing: Text(alarmTimeStr,
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
                onTap: _pickAlarmTime,
              ),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: const Text('ဟောမည့်နေ့ မနက် Notification'),
              subtitle: const Text('မနက် 07:00 နာရီတွင် ထပ်မံသတိပေးမည်'),
              value: s.sameDayNotifyEnabled,
              onChanged: (v) => widget.onUpdateSettings(s.copyWith(sameDayNotifyEnabled: v)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: OutlinedButton.icon(
                onPressed: widget.onTestAlarm,
                icon: const Icon(Icons.notifications_outlined, size: 18),
                label: const Text('စမ်းသပ် Alarm ပို့ကြည့်မည်'),
              ),
            ),
            const Divider(),

            _sectionHeader(context, 'Google Sheets Sync'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Apps Script Web App URL',
                      hintText: 'https://script.google.com/macros/s/.../exec',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonal(
                          onPressed: () {
                            widget.onUpdateSettings(
                                s.copyWith(googleSheetUrl: _urlCtrl.text.trim()));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Google Sheet URL သိမ်းပြီးပါပြီ')),
                            );
                          },
                          child: const Text('URL သိမ်းမည်', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: widget.isSyncing ? null : widget.onSyncTwoWay,
                          icon: widget.isSyncing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.sync, size: 16),
                          label: const Text('Sync', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.isSyncing ? null : widget.onPushSheet,
                          icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                          label: const Text('Sheet တင်', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: widget.isSyncing ? null : widget.onPullSheet,
                          icon: const Icon(Icons.cloud_download_outlined, size: 16),
                          label: const Text('Sheet မှယူ', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  if (s.lastSyncAt.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'နောက်ဆုံး Sync - ${s.lastSyncAt}',
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
            const Divider(),

            _sectionHeader(context, 'အသွင်အပြင်နှင့် ဖတ်ရှုမုဒ်'),
            SwitchListTile(
              secondary: const Icon(Icons.dark_mode_outlined),
              title: const Text('Dark Mode'),
              value: s.isDarkMode,
              onChanged: (v) => widget.onUpdateSettings(s.copyWith(isDarkMode: v)),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.screen_lock_portrait_outlined),
              title: const Text('တရားဟောချိန် စခရင်မပိတ်စေရန်'),
              value: s.keepScreenOn,
              onChanged: (v) => widget.onUpdateSettings(s.copyWith(keepScreenOn: v)),
            ),
            const Divider(),

            _sectionHeader(context, 'JSON Backup & Restore'),
            ListTile(
              leading: const Icon(Icons.file_upload_outlined),
              title: const Text('JSON Backup ထုတ်ယူမည်'),
              onTap: () {
                Navigator.of(context).pop();
                widget.onExportJson();
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('JSON ဖိုင်မှ ပြန်သွင်းမည်'),
              onTap: () {
                Navigator.of(context).pop();
                widget.onImportJson();
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _statPill(String label, int value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Text('$value',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
