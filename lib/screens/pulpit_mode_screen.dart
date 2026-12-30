import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../models/models.dart';
import '../widgets/highlighted_text.dart';

class PulpitModeScreen extends StatefulWidget {
  final Sermon sermon;
  final SermonCategory? category;
  final SermonCategory? subcategory;
  final double initialFontSize;
  final bool keepScreenOn;
  final ValueChanged<double> onFontSizeChanged;

  const PulpitModeScreen({
    super.key,
    required this.sermon,
    required this.category,
    this.subcategory,
    required this.initialFontSize,
    required this.keepScreenOn,
    required this.onFontSizeChanged,
  });

  @override
  State<PulpitModeScreen> createState() => _PulpitModeScreenState();
}

class _PulpitModeScreenState extends State<PulpitModeScreen> {
  late double _fontSize;
  int _seconds = 0;
  bool _running = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fontSize = widget.initialFontSize;
    if (widget.keepScreenOn) {
      WakelockPlus.enable();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WakelockPlus.disable();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
    } else {
      setState(() => _running = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        setState(() => _seconds++);
      });
    }
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _seconds = 0;
    });
  }

  String get _timerLabel {
    final m = (_seconds ~/ 60).toString().padLeft(2, '0');
    final s = (_seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _changeFont(double delta) {
    final next = (_fontSize + delta).clamp(14.0, 34.0);
    setState(() => _fontSize = next);
    widget.onFontSizeChanged(next);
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

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.timer_outlined, size: 18),
            const SizedBox(width: 6),
            Text(_timerLabel, style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: _toggleTimer,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(_running ? 'ခဏရပ်' : 'စတင်', style: const TextStyle(fontSize: 12)),
            ),
            IconButton(
              icon: const Icon(Icons.refresh, size: 18),
              tooltip: 'Timer ပြန်စ',
              onPressed: _resetTimer,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.text_decrease),
            tooltip: 'စာလုံးသေးရန်',
            onPressed: () => _changeFont(-2),
          ),
          IconButton(
            icon: const Icon(Icons.text_increase),
            tooltip: 'စာလုံးကြီးရန်',
            onPressed: () => _changeFont(2),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                        style: TextStyle(color: catColor, fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  if (widget.sermon.reference.isNotEmpty)
                    Text(
                      widget.sermon.reference,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.outline),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                widget.sermon.title,
                style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, height: 1.4),
              ),
              if (widget.sermon.quote.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withAlpha(24),
                    border: const Border(left: BorderSide(color: Color(0xFFD97706), width: 4)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '"${widget.sermon.quote}"',
                    style: TextStyle(fontSize: _fontSize - 2, fontStyle: FontStyle.italic, height: 1.6),
                  ),
                ),
              ],
              const Divider(height: 32),
              HighlightedSelectableText(
                widget.sermon.outline.isEmpty ? '(ဟောကြားမည့်အချက်အလက် မထည့်ရသေးပါ)' : widget.sermon.outline,
                style: TextStyle(fontSize: _fontSize, height: 1.85),
              ),
              if (widget.sermon.notes.isNotEmpty) ...[
                const Divider(height: 36),
                Text('အပိုမှတ်ချက် / ဥပမာများ',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                HighlightedSelectableText(
                  widget.sermon.notes,
                  style: TextStyle(fontSize: _fontSize - 2, height: 1.75),
                ),
              ],
              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
