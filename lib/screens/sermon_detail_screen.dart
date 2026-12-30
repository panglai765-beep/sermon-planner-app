import 'package:flutter/material.dart';
import '../models/models.dart';
import '../widgets/highlighted_text.dart';

class SermonDetailScreen extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final catColor =
        category != null ? colorFromKey(category!.colorKey) : theme.colorScheme.primary;
    final catLabel = category == null
        ? ''
        : (subcategory != null ? '${category!.name} › ${subcategory!.name}' : category!.name);
    final sorted = List<PreachSchedule>.of(history)
      ..sort((a, b) => b.date.compareTo(a.date));
    final upcomingSorted = history.where((sc) => !sc.isCompleted).toList()
      ..sort((a, b) => '${a.date}${a.time}'.compareTo('${b.date}${b.time}'));
    final nextUp = upcomingSorted.isNotEmpty ? upcomingSorted.first : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ဒေသနာ အသေးစိတ်'),
        actions: [
          IconButton(
            icon: Icon(
              sermon.isHighlighted ? Icons.star_rounded : Icons.star_border_rounded,
              color: sermon.isHighlighted ? const Color(0xFFEAB308) : null,
            ),
            tooltip: 'Highlight / အရေးကြီးမှတ်ရန်',
            onPressed: onToggleHighlight,
          ),
          IconButton(icon: const Icon(Icons.edit_outlined), tooltip: 'ပြင်ဆင်မည်', onPressed: onEdit),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'dup') onDuplicate();
              if (v == 'del') onDelete();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'dup', child: Text('မိတ္တူပွားမည် (Duplicate)')),
              PopupMenuItem(value: 'del', child: Text('ဖျက်မည်', style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: onOpenPulpit,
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
              if (sermon.reference.isNotEmpty)
                Text(sermon.reference,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            sermon.title,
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
          if (sermon.quote.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withAlpha(24),
                border: const Border(left: BorderSide(color: Color(0xFFD97706), width: 4)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('"${sermon.quote}"',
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
                Text('ဟောကြားမည့် အချက်အလက်များ',
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline)),
                const SizedBox(height: 8),
                HighlightedSelectableText(
                  sermon.outline.isEmpty ? '(မထည့်ရသေးပါ)' : sermon.outline,
                  style: const TextStyle(fontSize: 15, height: 1.75),
                ),
              ],
            ),
          ),
          if (sermon.notes.isNotEmpty) ...[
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
                  Text('ဥပမာ / အပိုမှတ်ချက်',
                      style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.outline)),
                  const SizedBox(height: 6),
                  HighlightedSelectableText(sermon.notes, style: const TextStyle(height: 1.65)),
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
                  onPressed: onAddUpcoming,
                  icon: const Icon(Icons.calendar_month, size: 18),
                  label: const Text('အချိန်ဇယားထည့်'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: onAddCompleted,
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
