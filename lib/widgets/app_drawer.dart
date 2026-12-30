import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/settings_service.dart';

class AppDrawer extends StatelessWidget {
  final AppSettings settings;
  final List<SermonCategory> categories;
  final List<Sermon> sermons;
  final String selectedCategoryId;
  final String selectedSubcategoryId;
  final int sermonCount;
  final int upcomingCount;
  final int completedCount;
  final bool isSyncing;
  final void Function(String categoryId, String subcategoryId) onSelectCategory;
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
    required this.categories,
    required this.sermons,
    required this.selectedCategoryId,
    required this.selectedSubcategoryId,
    required this.sermonCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.isSyncing,
    required this.onSelectCategory,
    required this.onUpdateSettings,
    required this.onManageCategories,
    required this.onTestAlarm,
    required this.onSyncTwoWay,
    required this.onPushSheet,
    required this.onPullSheet,
    required this.onExportJson,
    required this.onImportJson,
  });

  void _openSettingsPage(BuildContext context) {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _SettingsScreen(
          initialSettings: settings,
          isSyncing: isSyncing,
          onUpdateSettings: onUpdateSettings,
          onManageCategories: onManageCategories,
          onTestAlarm: onTestAlarm,
          onSyncTwoWay: onSyncTwoWay,
          onPushSheet: onPushSheet,
          onPullSheet: onPullSheet,
          onExportJson: onExportJson,
          onImportJson: onImportJson,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mainCats = categories.where((c) => !c.isSubcategory).toList();

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // Compact, clean header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(color: theme.colorScheme.primary),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu_book_rounded, color: Colors.white, size: 24),
                      const SizedBox(width: 10),
                      Text(
                        'ဒေသနာမှတ်စု',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'ဒေသနာ $sermonCount · ဟောရန် $upcomingCount · ဟောပြီး $completedCount',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),

            // Clean, spacious Category List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  ListTile(
                    dense: true,
                    selected: selectedCategoryId == 'all',
                    selectedTileColor: theme.colorScheme.primaryContainer.withAlpha(110),
                    leading: Icon(Icons.library_books_outlined,
                        size: 19, color: theme.colorScheme.primary),
                    title: const Text(
                      'ဒေသနာအားလုံး',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    trailing: Text(
                      '$sermonCount',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelectCategory('all', 'all');
                    },
                  ),
                  const Divider(height: 8, indent: 16, endIndent: 16),
                  ...mainCats.map((c) {
                    final cnt = sermons.where((sm) => sm.categoryId == c.id).length;
                    final subs = categories.where((sub) => sub.parentId == c.id).toList();
                    final isSelected =
                        selectedCategoryId == c.id && selectedSubcategoryId == 'all';
                    final cColor = colorFromKey(c.colorKey);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          dense: true,
                          visualDensity: const VisualDensity(vertical: -1),
                          selected: isSelected,
                          selectedTileColor: cColor.withAlpha(32),
                          leading: CircleAvatar(backgroundColor: cColor, radius: 5.5),
                          title: Text(
                            c.name,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            ),
                          ),
                          trailing: cnt > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: cColor.withAlpha(28),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '$cnt',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: cColor,
                                    ),
                                  ),
                                )
                              : Text(
                                  '0',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: theme.colorScheme.outline.withAlpha(140),
                                  ),
                                ),
                          onTap: () {
                            Navigator.of(context).pop();
                            onSelectCategory(c.id, 'all');
                          },
                        ),
                        ...subs.map((sub) {
                          final subCnt =
                              sermons.where((sm) => sm.subcategoryId == sub.id).length;
                          final subSelected =
                              selectedCategoryId == c.id && selectedSubcategoryId == sub.id;
                          return ListTile(
                            dense: true,
                            visualDensity: const VisualDensity(vertical: -2),
                            contentPadding: const EdgeInsets.only(left: 44, right: 16),
                            selected: subSelected,
                            selectedTileColor: cColor.withAlpha(28),
                            leading: Icon(Icons.subdirectory_arrow_right, size: 15, color: cColor),
                            title: Text(
                              sub.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: subSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            trailing: Text(
                              '$subCnt',
                              style: TextStyle(fontSize: 11, color: theme.colorScheme.outline),
                            ),
                            onTap: () {
                              Navigator.of(context).pop();
                              onSelectCategory(c.id, sub.id);
                            },
                          );
                        }),
                      ],
                    );
                  }),
                ],
              ),
            ),

            // Single clean Settings footer pinned at bottom
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.settings_outlined, color: theme.colorScheme.primary),
              title: const Text(
                'ဆက်တင်များ (Settings)',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              subtitle: const Text(
                'Alarm · Google Sheets · Dark Mode · Backup',
                style: TextStyle(fontSize: 11),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openSettingsPage(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsScreen extends StatefulWidget {
  final AppSettings initialSettings;
  final bool isSyncing;
  final ValueChanged<AppSettings> onUpdateSettings;
  final VoidCallback onManageCategories;
  final VoidCallback onTestAlarm;
  final VoidCallback onSyncTwoWay;
  final VoidCallback onPushSheet;
  final VoidCallback onPullSheet;
  final VoidCallback onExportJson;
  final VoidCallback onImportJson;

  const _SettingsScreen({
    required this.initialSettings,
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
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<_SettingsScreen> {
  late AppSettings _s;
  late TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _s = widget.initialSettings;
    _urlCtrl = TextEditingController(text: _s.googleSheetUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  void _apply(AppSettings updated) {
    setState(() => _s = updated);
    widget.onUpdateSettings(updated);
  }

  Future<void> _pickAlarmTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _s.alarmHour, minute: _s.alarmMinute),
    );
    if (picked != null) {
      _apply(_s.copyWith(alarmHour: picked.hour, alarmMinute: picked.minute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final alarmTimeStr =
        '${_s.alarmHour.toString().padLeft(2, '0')}:${_s.alarmMinute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('ဆက်တင်များ')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          ListTile(
            leading: const Icon(Icons.folder_copy_outlined),
            title: const Text('အမျိုးအစားနှင့် အခွဲများ ထပ်ထည့်ရန်'),
            subtitle: const Text('တနင်္ဂနွေဝတ်ပြုအခွဲများ ထပ်ထည့်နိုင်သည်'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).pop();
              widget.onManageCategories();
            },
          ),
          const Divider(),

          _sectionHeader(context, 'Alarm နှင့် သတိပေးချက်'),
          SwitchListTile(
            secondary: const Icon(Icons.alarm),
            title: const Text('၁ ရက်အလို Alarm'),
            subtitle: Text('ဟောမည့်နေ့မရောက်မီ ၁ ရက်အလို $alarmTimeStr တွင်'),
            value: _s.alarmEnabled,
            onChanged: (v) => _apply(_s.copyWith(alarmEnabled: v)),
          ),
          if (_s.alarmEnabled)
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('၁ ရက်အလို Alarm အချိန်'),
              trailing: Text(
                alarmTimeStr,
                style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
              ),
              onTap: _pickAlarmTime,
            ),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_active_outlined),
            title: const Text('ဟောမည့်နေ့ မနက် Notification'),
            subtitle: const Text('မနက် 07:00 နာရီတွင် ထပ်မံသတိပေးမည်'),
            value: _s.sameDayNotifyEnabled,
            onChanged: (v) => _apply(_s.copyWith(sameDayNotifyEnabled: v)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: OutlinedButton.icon(
              onPressed: widget.onTestAlarm,
              icon: const Icon(Icons.notifications_outlined, size: 18),
              label: const Text('စမ်းသပ် Alarm ပို့ကြည့်မည်'),
            ),
          ),
          const Divider(),

          _sectionHeader(context, 'Google Sheets Sync'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                  style: const TextStyle(fontSize: 12.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () {
                          _apply(_s.copyWith(googleSheetUrl: _urlCtrl.text.trim()));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Google Sheet URL သိမ်းပြီးပါပြီ')),
                          );
                        },
                        child: const Text('URL သိမ်းမည်'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: widget.onSyncTwoWay,
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Sync'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onPushSheet,
                        icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: const Text('Sheet တင်'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onPullSheet,
                        icon: const Icon(Icons.cloud_download_outlined, size: 18),
                        label: const Text('Sheet မှယူ'),
                      ),
                    ),
                  ],
                ),
                if (_s.lastSyncAt.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'နောက်ဆုံး Sync - ${_s.lastSyncAt}',
                    style: theme.textTheme.bodySmall,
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
            value: _s.isDarkMode,
            onChanged: (v) => _apply(_s.copyWith(isDarkMode: v)),
          ),
          SwitchListTile(
            secondary: const Icon(Icons.screen_lock_portrait_outlined),
            title: const Text('တရားဟောချိန် စခရင်မပိတ်စေရန်'),
            value: _s.keepScreenOn,
            onChanged: (v) => _apply(_s.copyWith(keepScreenOn: v)),
          ),
          const Divider(),

          _sectionHeader(context, 'JSON Backup & Restore'),
          ListTile(
            leading: const Icon(Icons.upload_file_outlined),
            title: const Text('JSON Backup ထုတ်ယူမည်'),
            onTap: () {
              Navigator.of(context).pop();
              widget.onExportJson();
            },
          ),
          ListTile(
            leading: const Icon(Icons.download_outlined),
            title: const Text('JSON ပြန်သွင်းမည်'),
            onTap: () {
              Navigator.of(context).pop();
              widget.onImportJson();
            },
          ),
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
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}
