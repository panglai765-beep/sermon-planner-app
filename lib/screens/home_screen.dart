import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../services/notification_service.dart';
import '../services/settings_service.dart';
import '../services/sheets_sync_service.dart';
import '../widgets/app_drawer.dart';
import '../widgets/highlighted_text.dart';
import 'pulpit_mode_screen.dart';
import 'schedule_form_sheet.dart';
import 'sermon_detail_screen.dart';
import 'sermon_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppSettings settings;
  final ValueChanged<AppSettings> onSettingsChanged;

  const HomeScreen({
    super.key,
    required this.settings,
    required this.onSettingsChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;
  List<SermonCategory> _categories = [];
  List<Sermon> _sermons = [];
  List<PreachSchedule> _schedules = [];

  String _schedFilter = 'upcoming';
  String _schedSearch = '';
  String _selectedCat = 'all';
  String _selectedSubCat = 'all';
  String _libSearch = '';
  bool _onlyHighlighted = false;
  bool _onlyScheduled = false;
  bool _isRefreshing = false;

  List<SermonCategory> get _mainCategories =>
      _categories.where((c) => !c.isSubcategory).toList();

  List<SermonCategory> _subcategoriesOf(String parentId) =>
      _categories.where((c) => c.parentId == parentId).toList();

  @override
  void initState() {
    super.initState();
    _loadLocalData();
  }

  Future<void> _loadLocalData({bool rescheduleNotifications = true}) async {
    final cats = await DatabaseHelper.instance.getCategories();
    final sermons = await DatabaseHelper.instance.getSermons();
    final schedules = await DatabaseHelper.instance.getSchedules();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _sermons = sermons;
      _schedules = schedules;
    });
    if (rescheduleNotifications) {
      await NotificationService.instance.rescheduleAll(
        schedules: schedules,
        sermons: sermons,
        settings: widget.settings,
      );
    }
  }

  Future<void> _handleRefresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      if (widget.settings.googleSheetUrl.trim().isNotEmpty) {
        final res = await SheetsSyncService.instance.syncTwoWay(widget.settings.googleSheetUrl);
        if (res.ok) {
          final now = DateTime.now();
          final stamp =
              '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
          widget.onSettingsChanged(widget.settings.copyWith(lastSyncAt: stamp));
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ဒေတာများကို Refresh လုပ်ပြီးပါပြီ')),
          );
        }
      }
      await _loadLocalData();
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _runSheetAction(Future<SyncResult> Function(String) fn) async {
    setState(() => _isRefreshing = true);
    try {
      final res = await fn(widget.settings.googleSheetUrl);
      if (res.ok) {
        final now = DateTime.now();
        final stamp =
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        widget.onSettingsChanged(widget.settings.copyWith(lastSyncAt: stamp));
        await _loadLocalData();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
      }
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  Future<void> _updateSettings(AppSettings updated) async {
    widget.onSettingsChanged(updated);
    await NotificationService.instance.rescheduleAll(
      schedules: _schedules,
      sermons: _sermons,
      settings: updated,
    );
  }

  SermonCategory? _catById(String id) {
    if (id.isEmpty) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  Sermon? _sermonById(String id) {
    for (final s in _sermons) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<SermonCategory?> _showAddCategoryDialog({String parentId = ''}) async {
    final ctrl = TextEditingController();
    final parent = parentId.isEmpty ? null : _catById(parentId);
    String selectedColor = parent?.colorKey ?? 'emerald';

    return showDialog<SermonCategory>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(parent == null
              ? 'အဓိက အမျိုးအစားအသစ် ထည့်ရန်'
              : '"${parent.name}" အောက် အခွဲအသစ်ထည့်ရန်'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  labelText: parent == null ? 'အမျိုးအစားအမည်' : 'အမျိုးအစားခွဲအမည်',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kCategoryColors.map((opt) {
                  final active = selectedColor == opt.key;
                  return ChoiceChip(
                    label: Text(opt.labelMy),
                    selected: active,
                    avatar: CircleAvatar(backgroundColor: opt.color, radius: 6),
                    onSelected: (_) => setDlg(() => selectedColor = opt.key),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('မလုပ်တော့ပါ')),
            FilledButton(
              onPressed: () async {
                final name = ctrl.text.trim();
                if (name.isEmpty) return;
                final nextOrder = _categories.length + 1;
                final cat = SermonCategory(
                  id: 'cat-${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  colorKey: selectedColor,
                  parentId: parentId,
                  sortOrder: nextOrder,
                  updatedAt: nowIso(),
                );
                await DatabaseHelper.instance.upsertCategory(cat);
                await _loadLocalData(rescheduleNotifications: false);
                if (ctx.mounted) Navigator.pop(ctx, cat);
              },
              child: const Text('ထည့်မည်'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showManageCategoriesDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final mains = _mainCategories;
          return AlertDialog(
            title: const Text('အမျိုးအစားနှင့် အခွဲများ'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                shrinkWrap: true,
                children: mains.map((c) {
                  final subs = _subcategoriesOf(c.id);
                  final count = _sermons.where((s) => s.categoryId == c.id).length;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        leading: CircleAvatar(backgroundColor: colorFromKey(c.colorKey), radius: 7),
                        title: Text('${c.name} ($count)',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'အမျိုးအစားခွဲထည့်',
                              icon: const Icon(Icons.subdirectory_arrow_right, size: 18),
                              onPressed: () async {
                                await _showAddCategoryDialog(parentId: c.id);
                                setDlg(() {});
                              },
                            ),
                            IconButton(
                              tooltip: 'ဖျက်မည်',
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                              onPressed: () async {
                                if (mains.length <= 1) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text('အနည်းဆုံး အမျိုးအစားတစ်ခု ရှိနေရပါမည်')),
                                  );
                                  return;
                                }
                                if (count > 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text('ဒေသနာ $count ပုဒ်ရှိနေသဖြင့် မဖျက်နိုင်သေးပါ')),
                                  );
                                  return;
                                }
                                await DatabaseHelper.instance.softDeleteCategory(c.id);
                                await _loadLocalData(rescheduleNotifications: false);
                                setDlg(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                      if (subs.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 24, bottom: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: subs.map((sub) {
                              final subCount =
                                  _sermons.where((s) => s.subcategoryId == sub.id).length;
                              return Chip(
                                label: Text('${sub.name} ($subCount)',
                                    style: const TextStyle(fontSize: 11)),
                                deleteIcon: const Icon(Icons.close, size: 14),
                                onDeleted: () async {
                                  if (subCount > 0) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                          content: Text(
                                              'ဤအခွဲထဲတွင် ဒေသနာ $subCount ပုဒ်ရှိနေသဖြင့် မဖျက်နိုင်သေးပါ')),
                                    );
                                    return;
                                  }
                                  await DatabaseHelper.instance.softDeleteCategory(sub.id);
                                  await _loadLocalData(rescheduleNotifications: false);
                                  setDlg(() {});
                                },
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
            actions: [
              TextButton.icon(
                onPressed: () async {
                  await _showAddCategoryDialog(parentId: '');
                  setDlg(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('အဓိကအသစ်'),
              ),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('ပိတ်မည်')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _openSermonForm({Sermon? existing}) async {
    final result = await Navigator.of(context).push<Sermon>(
      MaterialPageRoute(
        builder: (_) => SermonFormScreen(
          existing: existing,
          categories: _categories,
          defaultCategoryId: _selectedCat == 'all' ? null : _selectedCat,
          defaultSubcategoryId: _selectedSubCat == 'all' ? null : _selectedSubCat,
          onQuickAddCategory: ({String parentId = ''}) => _showAddCategoryDialog(parentId: parentId),
        ),
      ),
    );
    if (result != null) {
      await DatabaseHelper.instance.upsertSermon(result);
      await _loadLocalData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(existing == null ? 'ဒေသနာအသစ် သိမ်းပြီးပါပြီ' : 'ဒေသနာ ပြင်ဆင်ပြီးပါပြီ')),
        );
      }
    }
  }

  Future<void> _openScheduleSheet({
    PreachSchedule? existing,
    String? preselectedSermonId,
    String initialStatus = 'upcoming',
  }) async {
    if (_sermons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('အချိန်ဇယားမထည့်ခင် ဒေသနာတစ်ပုဒ် အရင်ထည့်သွင်းပါ')),
      );
      await _openSermonForm();
      return;
    }
    final result = await showModalBottomSheet<PreachSchedule>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ScheduleFormSheet(
        existing: existing,
        preselectedSermonId: preselectedSermonId,
        initialStatus: initialStatus,
        categories: _categories,
        sermons: _sermons,
        allSchedules: _schedules,
      ),
    );
    if (result != null) {
      await DatabaseHelper.instance.upsertSchedule(result);
      await _loadLocalData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.isCompleted
                ? 'ဟောပြီးစီးမှုမှတ်တမ်း သိမ်းပြီးပါပြီ'
                : 'အချိန်ဇယားနှင့် ၁ ရက်အလို Alarm သိမ်းပြီးပါပြီ'),
          ),
        );
      }
    }
  }

  Future<void> _openSermonDetail(Sermon sermon) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SermonDetailScreen(
          sermon: sermon,
          category: _catById(sermon.categoryId),
          subcategory: _catById(sermon.subcategoryId),
          history: _schedules.where((sc) => sc.sermonId == sermon.id).toList(),
          onOpenPulpit: () => _openPulpitMode(sermon),
          onEdit: () async {
            Navigator.pop(ctx);
            await _openSermonForm(existing: sermon);
          },
          onDuplicate: () async {
            final ts = nowIso();
            final copy = sermon.copyWith(
              id: 'sermon-${DateTime.now().millisecondsSinceEpoch}',
              title: '${sermon.title} (မိတ္တူ)',
              createdAt: ts,
              updatedAt: ts,
            );
            await DatabaseHelper.instance.upsertSermon(copy);
            await _loadLocalData(rescheduleNotifications: false);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ဒေသနာ မိတ္တူပွားပြီးပါပြီ')),
              );
            }
          },
          onDelete: () async {
            final ok = await showDialog<bool>(
              context: ctx,
              builder: (d) => AlertDialog(
                title: const Text('ဒေသနာ ဖျက်မည်လား?'),
                content: const Text('ဤဒေသနာနှင့် ဆက်စပ်နေသော အချိန်ဇယားများပါ ဖျက်သွားပါမည်။'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('မဖျက်ပါ')),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: Colors.red),
                    onPressed: () => Navigator.pop(d, true),
                    child: const Text('ဖျက်မည်'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await DatabaseHelper.instance.softDeleteSermon(sermon.id);
              await _loadLocalData();
              if (ctx.mounted) Navigator.pop(ctx);
            }
          },
          onAddUpcoming: () async {
            Navigator.pop(ctx);
            await _openScheduleSheet(preselectedSermonId: sermon.id, initialStatus: 'upcoming');
          },
          onAddCompleted: () async {
            Navigator.pop(ctx);
            await _openScheduleSheet(preselectedSermonId: sermon.id, initialStatus: 'completed');
          },
          onToggleHighlight: () async {
            final updated = sermon.copyWith(
              isHighlighted: !sermon.isHighlighted,
              updatedAt: nowIso(),
            );
            await DatabaseHelper.instance.upsertSermon(updated);
            await _loadLocalData(rescheduleNotifications: false);
            if (ctx.mounted) {
              Navigator.pop(ctx);
              _openSermonDetail(updated);
            }
          },
        ),
      ),
    );
  }

  void _openPulpitMode(Sermon sermon) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PulpitModeScreen(
          sermon: sermon,
          category: _catById(sermon.categoryId),
          subcategory: _catById(sermon.subcategoryId),
          initialFontSize: widget.settings.pulpitFontSize,
          keepScreenOn: widget.settings.keepScreenOn,
          onFontSizeChanged: (size) {
            widget.onSettingsChanged(widget.settings.copyWith(pulpitFontSize: size));
          },
        ),
      ),
    );
  }

  Future<void> _exportJson() async {
    final data = await DatabaseHelper.instance.exportAll(includeDeleted: false);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/sermon_planner_backup_${DateTime.now().millisecondsSinceEpoch}.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    await Share.shareXFiles([XFile(file.path)], text: 'ဒေသနာမှတ်စု JSON Backup');
  }

  Future<void> _importJson() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null || picked.files.single.path == null) return;
    try {
      final raw = await File(picked.files.single.path!).readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        await DatabaseHelper.instance.mergeFromPayload(decoded);
        await _loadLocalData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('JSON Backup မှ ဒေသနာများ ပြန်သွင်းပြီးပါပြီ')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('JSON ဖိုင်ဖတ်မရပါ - $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcomingCount = _schedules.where((s) => !s.isCompleted).length;
    final completedCount = _schedules.where((s) => s.isCompleted).length;

    return Scaffold(
      drawer: AppDrawer(
        settings: widget.settings,
        sermonCount: _sermons.length,
        upcomingCount: upcomingCount,
        completedCount: completedCount,
        isSyncing: _isRefreshing,
        onUpdateSettings: _updateSettings,
        onManageCategories: _showManageCategoriesDialog,
        onTestAlarm: () async {
          await NotificationService.instance.showTestAlarm();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('စမ်းသပ် Alarm ပို့လိုက်ပါပြီ')),
            );
          }
        },
        onSyncTwoWay: () => _runSheetAction(SheetsSyncService.instance.syncTwoWay),
        onPushSheet: () => _runSheetAction(SheetsSyncService.instance.pushToSheet),
        onPullSheet: () => _runSheetAction(SheetsSyncService.instance.pullFromSheet),
        onExportJson: _exportJson,
        onImportJson: _importJson,
      ),
      appBar: AppBar(
        title: Text(
          _tabIndex == 0 ? 'အချိန်ဇယားနှင့် နေရာ' : 'ဒေသနာ စာကြည့်တိုက်',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh / Sync',
            onPressed: _isRefreshing ? null : _handleRefresh,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tabIndex == 0) {
            _openScheduleSheet();
          } else {
            _openSermonForm();
          }
        },
        icon: Icon(_tabIndex == 0 ? Icons.calendar_month : Icons.add),
        label: Text(_tabIndex == 0 ? 'အချိန်ဇယားထည့်' : 'ဒေသနာအသစ်'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'အချိန်ဇယားနှင့် နေရာ',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_outlined),
            selectedIcon: Icon(Icons.library_books),
            label: 'စာကြည့်တိုက်',
          ),
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildScheduleTab(),
          _buildLibraryTab(),
        ],
      ),
    );
  }

  Widget _buildScheduleTab() {
    final q = _schedSearch.trim().toLowerCase();
    final filtered = _schedules.where((sc) {
      if (_schedFilter == 'upcoming' && sc.isCompleted) return false;
      if (_schedFilter == 'completed' && !sc.isCompleted) return false;
      if (q.isNotEmpty) {
        final s = _sermonById(sc.sermonId);
        final hay =
            '${sc.date} ${formatDateMy(sc.date)} ${sc.location} ${sc.occasion} ${sc.notes} ${s?.title ?? ''}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => _schedFilter == 'completed'
        ? '${b.date}${b.time}'.compareTo('${a.date}${a.time}')
        : '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'နေ့ရက်၊ နေရာ သို့မဟုတ် ခေါင်းစဉ် ရှာရန်...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _schedSearch = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('ဟောရန် ကျန်ရှိ'),
                  selected: _schedFilter == 'upcoming',
                  onSelected: (_) => setState(() => _schedFilter = 'upcoming'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('ဟောပြီးပြီ'),
                  selected: _schedFilter == 'completed',
                  onSelected: (_) => setState(() => _schedFilter = 'completed'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  avatar: const Icon(Icons.location_on_outlined, size: 16),
                  label: const Text('နေရာအလိုက်'),
                  selected: _schedFilter == 'by_location',
                  onSelected: (_) => setState(() => _schedFilter = 'by_location'),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('အားလုံး'),
                  selected: _schedFilter == 'all',
                  onSelected: (_) => setState(() => _schedFilter = 'all'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_schedFilter == 'by_location')
            ..._buildLocationGroupCards(q)
          else if (filtered.isEmpty)
            _emptyBox(
              Icons.event_note_outlined,
              'အချိန်ဇယား မရှိသေးပါ',
              'အောက်က "အချိန်ဇယားထည့်" ခလုတ်နဲ့ ဟောမည့်နေ့ရက်နဲ့ နေရာကို တစ်ခါတည်း တွဲထည့်နိုင်ပါတယ်။',
            )
          else
            ...filtered.map(_buildScheduleCard),
        ],
      ),
    );
  }

  List<Widget> _buildLocationGroupCards(String q) {
    final grouped = <String, List<PreachSchedule>>{};
    for (final sc in _schedules) {
      final loc = sc.location.trim().isEmpty ? 'မသတ်မှတ်ရသေး' : sc.location.trim();
      final s = _sermonById(sc.sermonId);
      if (q.isNotEmpty) {
        final hay = '$loc ${sc.date} ${formatDateMy(sc.date)} ${s?.title ?? ''}'.toLowerCase();
        if (!hay.contains(q)) continue;
      }
      grouped.putIfAbsent(loc, () => []).add(sc);
    }
    final locs = grouped.keys.toList()
      ..sort((a, b) => grouped[b]!.length.compareTo(grouped[a]!.length));

    if (locs.isEmpty) {
      return [
        _emptyBox(
          Icons.location_off_outlined,
          'နေရာမှတ်တမ်း မရှိသေးပါ',
          'အချိန်ဇယားထည့်လိုက်တာနဲ့ ဘယ်နေ့ ဘယ်နေရာမှာ ဟောမယ်/ဟောပြီးပြီဆိုတာ နေရာအလိုက် စုစည်းပေးပါမယ်။',
        ),
      ];
    }

    return locs.map((loc) {
      final items = grouped[loc]!..sort((a, b) => b.date.compareTo(a.date));
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.location_on, color: Color(0xFFD97706), size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(loc,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  ),
                  Text('${items.length} ကြိမ်', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const Divider(),
              ...items.map((sc) {
                final s = _sermonById(sc.sermonId);
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  onTap: s == null ? null : () => _openSermonDetail(s),
                  title: Text(
                    '${formatDateMy(sc.date)} · ${sc.time}',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  subtitle: Text(s?.title ?? '(ဖျက်ပြီးဒေသနာ)'),
                  trailing: Text(
                    sc.isCompleted ? 'ဟောပြီး' : _daysLabel(sc.date),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: sc.isCompleted
                          ? const Color(0xFF059669)
                          : const Color(0xFFD97706),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }).toList();
  }

  Widget _buildScheduleCard(PreachSchedule sc) {
    final sermon = _sermonById(sc.sermonId);
    final cat = sermon != null ? _catById(sermon.categoryId) : null;
    final sub = sermon != null ? _catById(sermon.subcategoryId) : null;
    final catColor = cat != null ? colorFromKey(cat.colorKey) : Theme.of(context).colorScheme.primary;
    final statusColor = sc.isCompleted ? const Color(0xFF059669) : const Color(0xFFD97706);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withAlpha(24),
                border: Border.all(color: statusColor.withAlpha(90)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.calendar_today_rounded, size: 15, color: statusColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${formatDateMy(sc.date)} · ${sc.time}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: statusColor,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: statusColor.withAlpha(35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          sc.isCompleted ? 'ဟောပြီးပြီ' : _daysLabel(sc.date),
                          style: TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold, color: statusColor),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(Icons.location_on_rounded, size: 15, color: statusColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${sc.location}${sc.occasion.isNotEmpty ? ' · ${sc.occasion}' : ''}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (cat != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: catColor.withAlpha(28),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  sub != null ? '${cat.name} › ${sub.name}' : cat.name,
                  style: TextStyle(fontSize: 11, color: catColor),
                ),
              ),
              const SizedBox(height: 6),
            ],
            InkWell(
              onTap: sermon == null ? null : () => _openSermonDetail(sermon),
              child: Text(
                sermon?.title ?? '(ဖျက်ပြီးဒေသနာ)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      decoration: sc.isCompleted ? TextDecoration.lineThrough : null,
                    ),
              ),
            ),
            if (sc.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(sc.notes, style: Theme.of(context).textTheme.bodySmall),
            ],
            const Divider(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (sermon != null)
                  TextButton.icon(
                    onPressed: () => _openPulpitMode(sermon),
                    icon: const Icon(Icons.menu_book, size: 16),
                    label: const Text('ဖတ်ရှုမုဒ်'),
                  ),
                IconButton(
                  tooltip: sc.isCompleted ? 'ဟောရန်ပြန်ပြောင်း' : 'ဟောပြီးပြီ မှတ်မယ်',
                  icon: Icon(
                    sc.isCompleted ? Icons.undo : Icons.check_circle_outline,
                    color: const Color(0xFF059669),
                  ),
                  onPressed: () async {
                    final updated = sc.copyWith(
                      status: sc.isCompleted ? 'upcoming' : 'completed',
                      updatedAt: nowIso(),
                    );
                    await DatabaseHelper.instance.upsertSchedule(updated);
                    await _loadLocalData();
                  },
                ),
                IconButton(
                  tooltip: 'ပြင်ဆင်မည်',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _openScheduleSheet(existing: sc),
                ),
                IconButton(
                  tooltip: 'ဖျက်မည်',
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () async {
                    await DatabaseHelper.instance.softDeleteSchedule(sc.id);
                    await _loadLocalData();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLibraryTab() {
    final q = _libSearch.trim().toLowerCase();
    final mains = _mainCategories;
    final currentSubs = _selectedCat == 'all' ? <SermonCategory>[] : _subcategoriesOf(_selectedCat);

    final filtered = _sermons.where((s) {
      if (_onlyHighlighted && !s.isHighlighted) return false;
      if (_onlyScheduled && !_schedules.any((sc) => sc.sermonId == s.id && !sc.isCompleted)) return false;
      if (_selectedCat != 'all' && s.categoryId != _selectedCat) return false;
      if (_selectedSubCat != 'all' && s.subcategoryId != _selectedSubCat) return false;
      if (q.isNotEmpty) {
        final hay = '${s.title} ${s.reference} ${s.quote} ${s.outline}'.toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 90),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'ဒေသနာခေါင်းစဉ်၊ ကိုးကားချက် ရှာရန်...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _libSearch = v),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  avatar: Icon(
                    _onlyScheduled ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 16,
                    color: const Color(0xFFD97706),
                  ),
                  label: const Text('ဟောရန်မှတ်ထား'),
                  selected: _onlyScheduled,
                  onSelected: (v) => setState(() => _onlyScheduled = v),
                ),
                const SizedBox(width: 6),
                FilterChip(
                  avatar: Icon(
                    _onlyHighlighted ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 16,
                    color: const Color(0xFFEAB308),
                  ),
                  label: const Text('Highlight'),
                  selected: _onlyHighlighted,
                  onSelected: (v) => setState(() => _onlyHighlighted = v),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: Text('အားလုံး (${_sermons.length})'),
                  selected: _selectedCat == 'all',
                  onSelected: (_) => setState(() {
                    _selectedCat = 'all';
                    _selectedSubCat = 'all';
                  }),
                ),
                const SizedBox(width: 6),
                ...mains.map((c) {
                  final cnt = _sermons.where((s) => s.categoryId == c.id).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      avatar: CircleAvatar(backgroundColor: colorFromKey(c.colorKey), radius: 5),
                      label: Text('${c.name} ($cnt)'),
                      selected: _selectedCat == c.id,
                      onSelected: (_) => setState(() {
                        _selectedCat = c.id;
                        _selectedSubCat = 'all';
                      }),
                    ),
                  );
                }),
              ],
            ),
          ),
          if (_selectedCat != 'all') ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (currentSubs.isNotEmpty) ...[
                    FilterChip(
                      label: const Text('အခွဲအားလုံး'),
                      selected: _selectedSubCat == 'all',
                      onSelected: (_) => setState(() => _selectedSubCat = 'all'),
                    ),
                    const SizedBox(width: 6),
                    ...currentSubs.map((sub) {
                      final subCnt = _sermons.where((s) => s.subcategoryId == sub.id).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text('${sub.name} ($subCnt)'),
                          selected: _selectedSubCat == sub.id,
                          onSelected: (_) => setState(() => _selectedSubCat = sub.id),
                        ),
                      );
                    }),
                  ],
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 16),
                    label: const Text('အမျိုးအစားခွဲအသစ်'),
                    onPressed: () => _showAddCategoryDialog(parentId: _selectedCat),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            _emptyBox(
              Icons.menu_book_outlined,
              'ဒေသနာ မရှိသေးပါ',
              'အောက်က "ဒေသနာအသစ်" ခလုတ်နဲ့ ကိုယ်တိုင်ထည့်နိုင်သလို ဘယ်ဘက်မီနူးက Google Sheet မှလည်း ပြန်ဆွဲယူနိုင်ပါတယ်။',
            )
          else
            ...filtered.map((s) {
              final cat = _catById(s.categoryId);
              final sub = _catById(s.subcategoryId);
              final catColor =
                  cat != null ? colorFromKey(cat.colorKey) : Theme.of(context).colorScheme.primary;
              final linked = _schedules.where((sc) => sc.sermonId == s.id).toList();
              final upcomingList = linked.where((sc) => !sc.isCompleted).toList()
                ..sort((a, b) => '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));
              final doneList = linked.where((sc) => sc.isCompleted).toList()
                ..sort((a, b) => '${b.date}${b.time}'.compareTo('${a.date}${a.time}'));
              final doneCnt = doneList.length;
              final upCnt = upcomingList.length;
              final nextUp = upcomingList.isNotEmpty ? upcomingList.first : null;
              final lastDone = doneList.isNotEmpty ? doneList.first : null;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openSermonDetail(s),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (cat != null)
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: catColor.withAlpha(30),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    sub != null ? '${cat.name} › ${sub.name}' : cat.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11, color: catColor),
                                  ),
                                ),
                              ),
                            const SizedBox(width: 8),
                            if (s.reference.isNotEmpty)
                              Text(s.reference, style: Theme.of(context).textTheme.bodySmall),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                s.isHighlighted ? Icons.star_rounded : Icons.star_border_rounded,
                                size: 20,
                                color: s.isHighlighted ? const Color(0xFFEAB308) : Theme.of(context).colorScheme.outline,
                              ),
                              onPressed: () async {
                                final updated = s.copyWith(
                                  isHighlighted: !s.isHighlighted,
                                  updatedAt: nowIso(),
                                );
                                await DatabaseHelper.instance.upsertSermon(updated);
                                await _loadLocalData(rescheduleNotifications: false);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(s.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        if (s.quote.isNotEmpty || s.outline.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            s.quote.isNotEmpty ? '"${s.quote}"' : HighlightedSelectableText.stripMarkers(s.outline),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                        if (nextUp != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                              color: const Color(0xFFD97706).withAlpha(28),
                              border: Border.all(color: const Color(0xFFD97706).withAlpha(110)),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.push_pin_rounded, size: 15, color: Color(0xFFD97706)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'ဟောရန်: ${formatDateMy(nextUp.date)} · ${nextUp.location}${upCnt > 1 ? ' (+${upCnt - 1})' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (lastDone != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF059669).withAlpha(22),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check_circle_outline, size: 14, color: Color(0xFF059669)),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'ဟောပြီး: ${formatDateMy(lastDone.date)} · ${lastDone.location}${doneCnt > 1 ? ' (စုစုပေါင်း $doneCnt ကြိမ်)' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              doneCnt == 0 && upCnt == 0
                                  ? 'မဟောရသေးပါ'
                                  : 'စီစဉ်ထား $upCnt · ဟောပြီး $doneCnt',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: () => _openScheduleSheet(
                                preselectedSermonId: s.id,
                                initialStatus: 'completed',
                              ),
                              child: const Text('ဟောပြီးမှတ်'),
                            ),
                            FilledButton.tonal(
                              onPressed: () => _openScheduleSheet(
                                preselectedSermonId: s.id,
                                initialStatus: 'upcoming',
                              ),
                              child: const Text('ဟောရန်မှတ်'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _emptyBox(IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, size: 42, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  String _daysLabel(String dateStr) {
    final target = DateTime.tryParse(dateStr);
    if (target == null) return 'စီစဉ်ထား';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = DateTime(target.year, target.month, target.day).difference(today).inDays;
    if (diff == 0) return 'ဒီနေ့';
    if (diff == 1) return 'မနက်ဖြန်';
    if (diff > 1) return 'နောက် $diff ရက်';
    return '${diff.abs()} ရက် ကျော်ပြီ';
  }
}