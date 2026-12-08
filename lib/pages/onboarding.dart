import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'period_editor.dart';
import 'home.dart';
import 'settings.dart';

class OnboardingPage extends StatefulWidget {
  final AppState st;
  const OnboardingPage(this.st, {super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingPage> {
  final _name = TextEditingController();
  String _type = 'school';
  final Set<int> _days = {1, 2, 3, 4, 5, 6};
  final List<Period> _items = [];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String? _timeConflict(List<Period> items) {
    final sorted = items.toList()..sort((a, b) => a.startMin.compareTo(b.startMin));
    for (var i = 1; i < sorted.length; i++) {
      if (sorted[i].startMin < sorted[i - 1].endMin) {
        return '${sorted[i - 1].name} اور ${sorted[i].name} کے اوقات آپس میں مل رہے ہیں۔';
      }
    }
    return null;
  }

  Future<void> _add(String kind) async {
    final sorted = _items.toList()..sort((a, b) => a.startMin.compareTo(b.startMin));
    final start = sorted.isEmpty ? 8 * 60 : sorted.last.endMin;
    final fresh = Period(
      id: 'new${DateTime.now().microsecondsSinceEpoch}',
      name: kind == 'break' ? 'وقفہ' : 'پیریڈ ${_items.where((p) => p.kind == 'period').length + 1}',
      startMin: start,
      endMin: start + (kind == 'break' ? 15 : 40),
      kind: kind,
      color: kind == 'break' ? kBreakColor : kPalette[_items.length % kPalette.length],
      warn: kind != 'break',
    );
    final result = await editPeriod(context, S(widget.st.data.languageCode), fresh);
    if (result == null || !mounted) return;
    final candidate = [..._items, result]..sort((a, b) => a.startMin.compareTo(b.startMin));
    final conflict = _timeConflict(candidate);
    if (conflict != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conflict)));
      return;
    }
    setState(() => _items
      ..clear()
      ..addAll(candidate));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('اندراج محفوظ ہوگیا'),
          action: SnackBarAction(
            label: kind == 'break' ? 'اگلا پیریڈ' : 'اگلا شامل کریں',
            onPressed: () => _add(kind == 'break' ? 'period' : 'period'),
          ),
        ),
      );
    }
  }

  Future<void> _edit(Period item) async {
    final result = await editPeriod(context, S(widget.st.data.languageCode), item);
    if (result == null || !mounted) return;
    final candidate = [..._items.where((p) => p.id != item.id), result]
      ..sort((a, b) => a.startMin.compareTo(b.startMin));
    final conflict = _timeConflict(candidate);
    if (conflict != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conflict)));
      return;
    }
    setState(() {
      _items
        ..clear()
        ..addAll(candidate);
    });
  }

  Future<void> _finish() async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    if (_days.isEmpty) return;
    final conflict = _timeConflict(_items);
    if (conflict != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conflict)));
      return;
    }
    d.inst = _name.text.trim().isEmpty ? s.t('app') : _name.text.trim();
    d.type = _type;
    final base = _items.toList()..sort((a, b) => a.startMin.compareTo(b.startMin));
    final days = <int, List<Period>>{};
    for (var wd = 1; wd <= 7; wd++) {
      days[wd] = clonePeriods(base);
    }
    d.profiles = [Profile(id: 'main', name: s.t('regular'), workDays: _days.toList()..sort(), days: days)];
    d.onboarded = true;
    await widget.st.save();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => HomePage(widget.st)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final types = ['school', 'madrasa', 'college', 'academy', 'quran'];
    final sorted = _items.toList()..sort((a, b) => a.startMin.compareTo(b.startMin));
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('setup')),
        actions: [
          IconButton(
            tooltip: s.t('settings'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsPage(widget.st),
                ),
              );
            },
          ),
          TextButton(
            onPressed: () async {
              final selected = await showModalBottomSheet<String>(
                context: context,
                showDragHandle: true,
                builder: (ctx) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final entry in S.supported.entries)
                        ListTile(
                          title: Text(entry.value),
                          trailing: d.languageCode == entry.key ? const Icon(Icons.check_circle, color: Colors.green) : null,
                          onTap: () => Navigator.pop(ctx, entry.key),
                        ),
                    ],
                  ),
                ),
              );
              if (selected != null) {
                d.languageCode = selected;
                await widget.st.save(resync: false);
                if (mounted) setState(() {});
              }
            },
            child: Text(s.t('language')),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(s.t('tagline'), style: TextStyle(fontSize: 16, color: Theme.of(context).colorScheme.primary)),
        const SizedBox(height: 16),
        TextField(controller: _name, decoration: InputDecoration(labelText: s.t('instName'), border: const OutlineInputBorder())),
        const SizedBox(height: 16),
        Text(s.t('instType')),
        Wrap(spacing: 8, children: [
          for (final t in types) ChoiceChip(label: Text(s.t(t)), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
        ]),
        const SizedBox(height: 16),
        Text(s.t('workDays')),
        Wrap(spacing: 6, children: [
          for (var wd = 1; wd <= 7; wd++)
            FilterChip(
              label: Text(s.day(wd)),
              selected: _days.contains(wd),
              onSelected: (v) => setState(() {
                if (v) {
                  _days.add(wd);
                } else {
                  _days.remove(wd);
                }
              }),
            ),
        ]),
        const SizedBox(height: 22),
        Text(s.t('buildYourTimetable'), style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 6),
        Text(s.t('buildTimetableHint'), style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        if (sorted.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(child: Text(s.t('noScheduleItems'))),
            ),
          ),
        for (var i = 0; i < sorted.length; i++)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(sorted[i].color),
                child: Icon(sorted[i].kind == 'break' ? Icons.coffee : Icons.school, color: Colors.white),
              ),
              title: Text(sorted[i].name),
              subtitle: Text('${fmt(sorted[i].startMin)} – ${fmt(sorted[i].endMin)}'),
              onTap: () => _edit(sorted[i]),
              trailing: IconButton(
                tooltip: s.t('delete'),
                icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => _items.removeWhere((p) => p.id == sorted[i].id)),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => _add('period'),
              icon: const Icon(Icons.add),
              label: Text(s.t('addPeriod')),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => _add('break'),
              icon: const Icon(Icons.coffee),
              label: Text(s.t('addBreak')),
            ),
          ),
        ]),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: _days.isEmpty ? null : _finish,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(s.t('finish')),
          ),
        ),
      ]),
    );
  }
}
