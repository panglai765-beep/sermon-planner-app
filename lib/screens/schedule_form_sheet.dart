import 'package:flutter/material.dart';
import '../models/models.dart';

class ScheduleFormSheet extends StatefulWidget {
  final PreachSchedule? existing;
  final String? preselectedSermonId;
  final String initialStatus;
  final List<SermonCategory> categories;
  final List<Sermon> sermons;
  final List<PreachSchedule> allSchedules;

  const ScheduleFormSheet({
    super.key,
    this.existing,
    this.preselectedSermonId,
    this.initialStatus = 'upcoming',
    required this.categories,
    required this.sermons,
    required this.allSchedules,
  });

  @override
  State<ScheduleFormSheet> createState() => _ScheduleFormSheetState();
}

class _ScheduleFormSheetState extends State<ScheduleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  String _catFilter = 'all';
  String _sermonId = '';
  late String _date;
  late String _time;
  late String _status;
  late TextEditingController _locationCtrl;
  late TextEditingController _occasionCtrl;
  late TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final defaultDate = widget.initialStatus == 'completed'
        ? DateTime.now()
        : DateTime.now().add(const Duration(days: 1));
    _date = e?.date ?? _fmtDate(defaultDate);
    _time = e?.time ?? '09:30';
    _status = e?.status ?? widget.initialStatus;
    _sermonId = e?.sermonId ??
        widget.preselectedSermonId ??
        (widget.sermons.isNotEmpty ? widget.sermons.first.id : '');
    _locationCtrl = TextEditingController(text: e?.location ?? '');
    _occasionCtrl = TextEditingController(text: e?.occasion ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _locationCtrl.dispose();
    _occasionCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  String _fmtDate(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  List<SermonCategory> get _mainCategories =>
      widget.categories.where((c) => !c.isSubcategory).toList();

  List<Sermon> get _filteredSermons {
    if (_catFilter == 'all') return widget.sermons;
    return widget.sermons.where((s) => s.categoryId == _catFilter).toList();
  }

  List<String> get _knownLocations {
    final set = <String>{};
    for (final sc in widget.allSchedules) {
      if (sc.location.trim().isNotEmpty) set.add(sc.location.trim());
    }
    return set.toList();
  }

  PreachSchedule? get _duplicateMatch {
    final loc = _locationCtrl.text.trim().toLowerCase();
    if (_sermonId.isEmpty || loc.isEmpty) return null;
    for (final sc in widget.allSchedules) {
      if (widget.existing != null && sc.id == widget.existing!.id) continue;
      if (sc.sermonId == _sermonId && sc.location.trim().toLowerCase() == loc) {
        return sc;
      }
    }
    return null;
  }

  Future<void> _pickDate() async {
    final parsed = DateTime.tryParse(_date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed,
      firstDate: DateTime(2015),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => _date = _fmtDate(picked));
    }
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final init = TimeOfDay(
      hour: parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9,
      minute: parts.length == 2 ? (int.tryParse(parts[1]) ?? 30) : 30,
    );
    final picked = await showTimePicker(context: context, initialTime: init);
    if (picked != null) {
      setState(() {
        _time =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_sermonId.isEmpty) return;
    final sc = PreachSchedule(
      id: widget.existing?.id ?? 'sched-${DateTime.now().millisecondsSinceEpoch}',
      sermonId: _sermonId,
      date: _date,
      time: _time,
      location: _locationCtrl.text.trim(),
      occasion: _occasionCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      status: _status,
      updatedAt: nowIso(),
    );
    Navigator.of(context).pop(sc);
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredSermons;
    if (list.isNotEmpty && !list.any((s) => s.id == _sermonId)) {
      _sermonId = list.first.id;
    }
    final dup = _duplicateMatch;
    final knownLocs = _knownLocations;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.existing != null
                        ? 'အချိန်ဇယား ပြင်ဆင်ရန်'
                        : (_status == 'completed'
                            ? 'ဟောပြီးစီးမှု မှတ်တမ်းထည့်ရန်'
                            : 'ဟောကြားမည့် အချိန်ဇယားထည့်ရန်'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _catFilter,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'အမျိုးအစားဖြင့် စစ်ထုတ်ရန်',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(value: 'all', child: Text('အမျိုးအစားအားလုံး')),
                  ..._mainCategories.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      )),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _catFilter = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: list.any((s) => s.id == _sermonId) ? _sermonId : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'ဒေသနာ ရွေးချယ်ရန် *',
                  border: OutlineInputBorder(),
                ),
                items: list
                    .map((s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.title, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _sermonId = v);
                },
                validator: (v) => (v == null || v.isEmpty) ? 'ဒေသနာ ရွေးချယ်ပါ' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(formatDateMy(_date)),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickTime,
                      icon: const Icon(Icons.access_time, size: 18),
                      label: Text(_time),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _locationCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'ဟောကြားမည့် / ဟောခဲ့သော နေရာ *',
                  hintText: 'ဥပမာ - မြစ်ကြီးနား ဗဟိုခန်းမ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'နေရာအမည် ထည့်သွင်းပါ' : null,
              ),
              if (knownLocs.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: knownLocs.take(6).map((loc) {
                    return ActionChip(
                      label: Text(loc, style: const TextStyle(fontSize: 12)),
                      onPressed: () => setState(() => _locationCtrl.text = loc),
                    );
                  }).toList(),
                ),
              ],
              if (dup != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withAlpha(30),
                    border: Border.all(color: const Color(0xFFD97706)),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'သတိပေးချက် - ဤဒေသနာကို "${dup.location}" တွင် ${formatDateMy(dup.date)} ၌ ${dup.isCompleted ? 'ဟောကြားဖူးပြီးသား' : 'စီစဉ်ထားပြီးသား'} ဖြစ်ပါသည်။',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'upcoming',
                    icon: Icon(Icons.event_available, size: 18),
                    label: Text('ဟောရန် စီစဉ်ထား'),
                  ),
                  ButtonSegment(
                    value: 'completed',
                    icon: Icon(Icons.check_circle_outline, size: 18),
                    label: Text('ဟောကြားပြီးပြီ'),
                  ),
                ],
                selected: {_status},
                onSelectionChanged: (set) => setState(() => _status = set.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _occasionCtrl,
                decoration: const InputDecoration(
                  labelText: 'အစီအစဉ် / ပွဲအမျိုးအစား',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'အထူးမှတ်ချက်',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('သိမ်းဆည်းမည်'),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
