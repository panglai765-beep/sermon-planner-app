import 'package:flutter/material.dart';
import '../models/models.dart';
import '../widgets/highlighted_text.dart';

class SermonFormScreen extends StatefulWidget {
  final Sermon? existing;
  final List<SermonCategory> categories;
  final String? defaultCategoryId;
  final String? defaultSubcategoryId;
  final Future<SermonCategory?> Function({String parentId}) onQuickAddCategory;

  const SermonFormScreen({
    super.key,
    this.existing,
    required this.categories,
    this.defaultCategoryId,
    this.defaultSubcategoryId,
    required this.onQuickAddCategory,
  });

  @override
  State<SermonFormScreen> createState() => _SermonFormScreenState();
}

class _SermonFormScreenState extends State<SermonFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late List<SermonCategory> _categories;
  late String _categoryId;
  late String _subcategoryId;
  late TextEditingController _titleCtrl;
  late TextEditingController _refCtrl;
  late TextEditingController _quoteCtrl;
  late TextEditingController _outlineCtrl;
  late TextEditingController _notesCtrl;
  bool _isHighlighted = false;
  bool _showHighlightPreview = false;

  List<SermonCategory> get _mainCategories =>
      _categories.where((c) => !c.isSubcategory).toList();

  List<SermonCategory> get _subcategories =>
      _categories.where((c) => c.parentId == _categoryId).toList();

  @override
  void initState() {
    super.initState();
    _categories = List.of(widget.categories);
    final mains = _mainCategories;
    _categoryId = widget.existing?.categoryId ??
        widget.defaultCategoryId ??
        (mains.isNotEmpty ? mains.first.id : '');
    if (mains.isNotEmpty && !mains.any((c) => c.id == _categoryId)) {
      _categoryId = mains.first.id;
    }
    _subcategoryId = widget.existing?.subcategoryId ?? widget.defaultSubcategoryId ?? '';
    if (_subcategoryId.isNotEmpty && !_subcategories.any((c) => c.id == _subcategoryId)) {
      _subcategoryId = '';
    }
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _refCtrl = TextEditingController(text: widget.existing?.reference ?? '');
    _quoteCtrl = TextEditingController(text: widget.existing?.quote ?? '');
    _outlineCtrl = TextEditingController(text: widget.existing?.outline ?? '');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
    _isHighlighted = widget.existing?.isHighlighted ?? false;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _refCtrl.dispose();
    _quoteCtrl.dispose();
    _outlineCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _applyHighlight(String prefix) {
    final text = _outlineCtrl.text;
    final sel = _outlineCtrl.selection;
    if (!sel.isValid || sel.start == sel.end) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Highlight လုပ်ချင်တဲ့ စာသားကို အရင် Select မှတ်ပါ')),
      );
      return;
    }
    final selected = text.substring(sel.start, sel.end);
    final cleaned = HighlightedSelectableText.stripMarkers(selected);
    final wrapped = '==$prefix$cleaned==';
    final nextText = text.replaceRange(sel.start, sel.end, wrapped);
    _outlineCtrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: sel.start + wrapped.length),
    );
    setState(() {});
  }

  void _clearHighlightSelection() {
    final text = _outlineCtrl.text;
    final sel = _outlineCtrl.selection;
    if (!sel.isValid || sel.start == sel.end) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Highlight ဖျက်ချင်တဲ့ စာသားကို Select မှတ်ပါ')),
      );
      return;
    }
    final selected = text.substring(sel.start, sel.end);
    final cleaned = HighlightedSelectableText.stripMarkers(selected);
    final nextText = text.replaceRange(sel.start, sel.end, cleaned);
    _outlineCtrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: sel.start + cleaned.length),
    );
    setState(() {});
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final ts = nowIso();
    final sermon = Sermon(
      id: widget.existing?.id ?? 'sermon-${DateTime.now().millisecondsSinceEpoch}',
      title: _titleCtrl.text.trim(),
      categoryId: _categoryId,
      subcategoryId: _subcategoryId,
      reference: _refCtrl.text.trim(),
      quote: _quoteCtrl.text.trim(),
      outline: _outlineCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      createdAt: widget.existing?.createdAt ?? ts,
      updatedAt: ts,
      isHighlighted: _isHighlighted,
    );
    Navigator.of(context).pop(sermon);
  }

  @override
  Widget build(BuildContext context) {
    final mains = _mainCategories;
    final subs = _subcategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'ဒေသနာအသစ် ထည့်ရန်' : 'ဒေသနာ ပြင်ဆင်ရန်'),
        actions: [
          TextButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('သိမ်းမည်'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'ဒေသနာခေါင်းစဉ် *',
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'ခေါင်းစဉ် ထည့်သွင်းပါ' : null,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: mains.any((c) => c.id == _categoryId) ? _categoryId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'အဓိက အမျိုးအစား *',
                      border: OutlineInputBorder(),
                    ),
                    items: mains
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _categoryId = v;
                          _subcategoryId = '';
                        });
                      }
                    },
                    validator: (v) => (v == null || v.isEmpty) ? 'အမျိုးအစား ရွေးချယ်ပါ' : null,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'အဓိကအမျိုးအစားအသစ်ထည့်',
                  icon: const Icon(Icons.create_new_folder_outlined),
                  onPressed: () async {
                    final added = await widget.onQuickAddCategory(parentId: '');
                    if (added != null) {
                      setState(() {
                        _categories.add(added);
                        _categoryId = added.id;
                        _subcategoryId = '';
                      });
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: subs.any((c) => c.id == _subcategoryId) ? _subcategoryId : '',
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'အမျိုးအစားခွဲ (ရွေးချယ်မှု / ဥပမာ - တနင်္ဂနွေအခွဲများ)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: '', child: Text('(အမျိုးအစားခွဲ မရွေးပါ)')),
                      ...subs.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.name, overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) => setState(() => _subcategoryId = v ?? ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'ဤအမျိုးအစားအောက် အခွဲအသစ်ထည့်',
                  icon: const Icon(Icons.subdirectory_arrow_right),
                  onPressed: _categoryId.isEmpty
                      ? null
                      : () async {
                          final added = await widget.onQuickAddCategory(parentId: _categoryId);
                          if (added != null) {
                            setState(() {
                              _categories.add(added);
                              _subcategoryId = added.id;
                            });
                          }
                        },
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _refCtrl,
              decoration: const InputDecoration(
                labelText: 'ကိုးကားချက် / ကျမ်းချက်',
                hintText: 'ဥပမာ - မာကု ၄:၃၅-၄၁',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _quoteCtrl,
              decoration: const InputDecoration(
                labelText: 'အနှစ်ချုပ်စာသား / Key Quote',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text('စာသား Highlight ခြယ်ရန်',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => setState(() => _showHighlightPreview = !_showHighlightPreview),
                  icon: Icon(_showHighlightPreview ? Icons.edit_note : Icons.visibility_outlined, size: 16),
                  label: Text(_showHighlightPreview ? 'ပြန်ပြင်မည်' : 'အကြိုကြည့်မည်',
                      style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...kHighlightColors.map((c) => ActionChip(
                      avatar: CircleAvatar(backgroundColor: c.dotColor, radius: 6),
                      label: Text(c.labelMy, style: const TextStyle(fontSize: 12)),
                      onPressed: () => _applyHighlight(c.prefix),
                    )),
                ActionChip(
                  avatar: const Icon(Icons.format_clear, size: 15),
                  label: const Text('ဖျက်', style: TextStyle(fontSize: 12)),
                  onPressed: _clearHighlightSelection,
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_showHighlightPreview)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withAlpha(110),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                ),
                child: HighlightedSelectableText(
                  _outlineCtrl.text.isEmpty ? '(စာသား မရှိသေးပါ)' : _outlineCtrl.text,
                  style: const TextStyle(fontSize: 15, height: 1.75),
                ),
              )
            else
              TextFormField(
              controller: _outlineCtrl,
              decoration: const InputDecoration(
                labelText: 'ဟောကြားမည့် အချက်အလက်များ (Outline) *',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              maxLines: 10,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'ဟောကြားမည့်အချက်အလက် ထည့်သွင်းပါ' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'ဥပမာ / ပုံပြင် / အပိုမှတ်ချက်',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              secondary: Icon(
                _isHighlighted ? Icons.star_rounded : Icons.star_border_rounded,
                color: _isHighlighted ? const Color(0xFFEAB308) : null,
              ),
              title: const Text('အရေးကြီးဒေသနာ (Highlight ★) မှတ်ထားမည်'),
              value: _isHighlighted,
              onChanged: (v) => setState(() => _isHighlighted = v),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('ဒေသနာ သိမ်းဆည်းမည်'),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
