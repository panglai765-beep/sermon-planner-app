import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/database_helper.dart';
import '../widgets/highlighted_text.dart';

class SermonDetailScreen extends StatefulWidget {
  final Sermon sermon;
  final SermonCategory? category;
  final SermonCategory? subcategory;
  final List<PreachSchedule> history;
  final VoidCallback onOpenPulpit;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onAddUpcoming;
  final VoidCallback onAddCompleted;
  final VoidCallback onToggleHighlight;

  const SermonDetailScreen({
    super.key,
    required this.sermon,
    required this.category,
    this.subcategory,
    required this.history,
    required this.onOpenPulpit,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onAddUpcoming,
    required this.onAddCompleted,
    required this.onToggleHighlight,
  });

  @override
  State<SermonDetailScreen> createState() => _SermonDetailScreenState();
}

class _SermonDetailScreenState extends State<SermonDetailScreen> {
  late Sermon _sermon;

  @override
  void initState() {
    super.initState();
    _sermon = widget.sermon;
  }

  @override
  void didUpdateWidget(covariant SermonDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sermon.id != widget.sermon.id ||
        oldWidget.sermon.updatedAt != widget.sermon.updatedAt) {
      _sermon = widget.sermon;
    }
  }

  Future<void> _updateOutline(String newOutline) async {
    final updated = _sermon.copyWith(outline: newOutline, updatedAt: nowIso());
    setState(() => _sermon = updated);
    await DatabaseHelper.instance.upsertSermon(updated);
  }

  Future<void> _updateNotes(String newNotes) async {
    final updated = _sermon.copyWith(notes: newNotes, updatedAt: nowIso());
    setState(() => _sermon = updated);
    await DatabaseHelper.instance.upsertSermon(updated);
  }

  Future<void> _showRemoveHighlightsSheet({
    required String title,
    required String rawText,
    required Future<void> Function(String) onSave,
  }) async {
    String current = rawText;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final items = HighlightedSelectableText.extractHighlights(current);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '$title — Highlight များ (${items.length})',
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (items.isNotEmpty)
                        TextButton(
                          onPressed: () async {
                            final cleared = HighlightedSelectableText.stripMarkers(current);
                            current = cleared;
                            await onSave(cleared);
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text('အားလုံးဖျက်', style: TextStyle(color: Colors.red)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Text('Highlight မရှိတော့ပါ', textAlign: TextAlign.center),
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(ctx).size.height * 0.45,
                      ),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, idx) {
                          final item = items[idx];
                          final def = HighlightedSelectableText.colorDefForPrefix(item.prefix);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(backgroundColor: def.dotColor, radius: 7),
                            title: Text(
                              item.content,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13.5),
                            ),
                            trailing: IconButton(
                              tooltip: 'Highlight ဖျက်မည်',
                              icon: const Icon(Icons.close, color: Colors.red, size: 20),
                              onPressed: () async {
                                final updated =
                                    HighlightedSelectableText.removeHighlightAt(current, idx);
                                current = updated;
                                await onSave(updated);
                                setSheet(() {});
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catColor = widget.category != null
        ? colorFromKey(widget.category!.colorKey)
        : theme.colorScheme.primary;
    final catLabel = widget.category == null
        ? ''
        : (widget.subcategory != null
            ? '${widget.category!.name} › ${widget.subcategory!.name}'
            : widget.category!.name);
    final sorted = List<PreachSchedule>.of(widget.history)
      ..sort((a, b) => b.date.compareTo(a.date));
    final upcomingSorted = widget.history.where((sc) => !sc.isCompleted).toList()
      ..sort((a, b) => '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));
    final nextUp = upcomingSorted.isNotEmpty ? upcomingSorted.first : null;
    final outlineHighlights = HighlightedSelectableText.extractHighlights(_sermon.outline);
    final notesHighlights = HighlightedSelectableText.extractHighlights(_sermon.notes);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ဒေသနာ အသေးစိတ်'),
        actions: [
          IconButton(
            icon: Icon(
              _sermon.isHighlighted ? Icons.star_rounded : Icons.star_border_rounded,
              color: _sermon.isHighlighted ? const Color(0xFFEAB308) : null,
            ),
            tooltip: 'Highlight / အရေးကြီးမှတ်ရန်',
            onPressed: widget.onToggleHighlight,
          ),
          IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'ပြင်ဆင်မည်',
              onPressed: widget.onEdit),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'dup') widget.onDuplicate();
              if (v == 'del') widget.onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'dup', child: Text('မိတ္တူပွားမည် (Duplicate)')),
              PopupMenuItem(
                  value: 'del', child: Text('ဖျက်မည်', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onOpenPulpit,
        icon: const Icon(Icons.menu_book_rounded),
        label: const Text('ဟောကြားချိန် ဖတ်ရှုမုဒ်'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (catLabel.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: catColor.withAlpha(35),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    catLabel,
                    style: TextStyle(color: catColor, fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              if (_sermon.reference.isNotEmpty)
                Text(_sermon.reference,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _sermon.title,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          if (nextUp != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withAlpha(28),
                border: Border.all(color: const Color(0xFFD97706).withAlpha(120)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.push_pin_rounded, size: 18, color: Color(0xFFD97706)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ဟောရန် မှတ်ထားသည် - ${formatDateMy(nextUp.date)} (${nextUp.time}) · ${nextUp.location}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_sermon.quote.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withAlpha(24),
                border: const Border(left: BorderSide(color: Color(0xFFD97706), width: 4)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('"${_sermon.quote}"',
                  style: const TextStyle(fontStyle: FontStyle.italic, height: 1.6)),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withAlpha(110),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ဟောကြားမည့် အချက်အလက်များ',
                              style: theme.textTheme.labelMedium
                                  ?.copyWith(color: theme.colorScheme.outline)),
                          Text(
                            'စာသားကို ဖိရွေးပြီး တိုက်ရိုက် Highlight လုပ်/ဖျက်နိုင်သည်',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10.5,
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (outlineHighlights.isNotEmpty)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        ),
                        onPressed: () => _showRemoveHighlightsSheet(
                          title: 'အချက်အလက်',
                          rawText: _sermon.outline,
                          onSave: _updateOutline,
                        ),
                        icon: const Icon(Icons.highlight_off_rounded, size: 16),
                        label: Text(
                          'Highlight (${outlineHighlights.length})',
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                HighlightedSelectableText(
                  _sermon.outline.isEmpty ? '(မထည့်ရသေးပါ)' : _sermon.outline,
                  style: const TextStyle(fontSize: 15, height: 1.75),
                  onTextChanged: _sermon.outline.isEmpty ? null : _updateOutline,
                ),
              ],
            ),
          ),
          if (_sermon.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('ဥပမာ / အပိုမှတ်ချက်',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: theme.colorScheme.outline)),
                      ),
                      if (notesHighlights.isNotEmpty)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          ),
                          onPressed: () => _showRemoveHighlightsSheet(
                            title: 'မှတ်ချက်',
                            rawText: _sermon.notes,
                            onSave: _updateNotes,
                          ),
                          icon: const Icon(Icons.highlight_off_rounded, size: 16),
                          label: Text(
                            'Highlight (${notesHighlights.length})',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  HighlightedSelectableText(
                    _sermon.notes,
                    style: const TextStyle(height: 1.65),
                    onTextChanged: _updateNotes,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text(
            'ဟောကြားခဲ့သော / စီစဉ်ထားသော မှတ်တမ်း',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.onAddUpcoming,
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: const Text('အချိန်ဇယားထည့်'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: widget.onAddCompleted,
                  icon: const Icon(Icons.history_edu, size: 18),
                  label: const Text('ဟောပြီးမှတ်တမ်းထည့်'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'ဤဒေသနာအတွက် ဟောကြားမှုမှတ်တမ်း မရှိသေးပါ။',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
              ),
            )
          else
            ...sorted.map((sc) {
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    sc.isCompleted ? Icons.check_circle : Icons.schedule,
                    color: sc.isCompleted ? const Color(0xFF059669) : const Color(0xFFD97706),
                  ),
                  title: Text(sc.location, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    '${formatDateMy(sc.date)} · ${sc.time}${sc.occasion.isNotEmpty ? ' · ${sc.occasion}' : ''}',
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (sc.isCompleted ? const Color(0xFF059669) : const Color(0xFFD97706))
                          .withAlpha(30),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      sc.isCompleted ? 'ဟောပြီး' : 'စီစဉ်ထား',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: sc.isCompleted ? const Color(0xFF059669) : const Color(0xFFD97706),
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
