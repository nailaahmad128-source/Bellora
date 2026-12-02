import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';

Future<Period?> editPeriod(BuildContext context, S s, Period p) {
  final name = TextEditingController(text: p.name);
  int sMin = p.startMin;
  int eMin = p.endMin;
  int color = p.color;
  String kind = p.kind;
  bool warn = p.warn;
  return showDialog<Period>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      Future<int?> pick(int m) async {
        final t = await showTimePicker(context: ctx, initialTime: TimeOfDay(hour: m ~/ 60 % 24, minute: m % 60));
        return t == null ? null : t.hour * 60 + t.minute;
      }

      return AlertDialog(
        title: Text(s.t('edit')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: InputDecoration(labelText: s.t('name'))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final v = await pick(sMin);
                    if (v != null) setS(() => sMin = v);
                  },
                  child: Text('${s.t('start')} ${fmt(sMin)}'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final v = await pick(eMin);
                    if (v != null) setS(() => eMin = v);
                  },
                  child: Text('${s.t('end')} ${fmt(eMin)}'),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'period', label: Text(s.t('periodKind'))),
                ButtonSegment(value: 'break', label: Text(s.t('breakKind'))),
              ],
              selected: {kind},
              onSelectionChanged: (v) => setS(() => kind = v.first),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in [...kPalette, kBreakColor])
                GestureDetector(
                  onTap: () => setS(() => color = c),
                  child: CircleAvatar(radius: 14, backgroundColor: Color(c), child: color == c ? const Icon(Icons.check, size: 16, color: Colors.white) : null),
                ),
            ]),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(s.t('warnBell')), value: warn, onChanged: (v) => setS(() => warn = v)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
          FilledButton(
            onPressed: eMin > sMin
                ? () => Navigator.pop(
                      ctx,
                      Period(id: p.id, name: name.text.trim().isEmpty ? p.name : name.text.trim(), startMin: sMin, endMin: eMin, kind: kind, color: color, warn: warn),
                    )
                : null,
            child: Text(s.t('save')),
          ),
        ],
      );
    }),
  );
}

/// Reusable list of periods with add / edit / delete. The parent owns the data.
class PeriodListView extends StatelessWidget {
  final S s;
  final List<Period> periods;
  final ValueChanged<List<Period>> onChanged;
  const PeriodListView({super.key, required this.s, required this.periods, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final ps = periods.toList()..sort((a, b) => a.startMin.compareTo(b.startMin));
    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 90), children: [
      if (ps.isEmpty) Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(s.t('noPeriods')))),
      for (final p in ps)
        Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            leading: CircleAvatar(backgroundColor: Color(p.color), radius: 10),
            title: Text(p.name),
            subtitle: Text('${fmt(p.startMin)} - ${fmt(p.endMin)}'),
            onTap: () async {
              final r = await editPeriod(context, s, p);
              if (r == null) return;
              final candidate = [...ps.where((x) => x.id != p.id), r]..sort((a, b) => a.startMin.compareTo(b.startMin));
              final conflict = _overlap(candidate);
              if (conflict != null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conflict)));
                return;
              }
              onChanged(candidate);
            },
            trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onChanged(ps.where((x) => x.id != p.id).toList())),
          ),
        ),
      const SizedBox(height: 8),
      FilledButton.tonalIcon(
        icon: const Icon(Icons.add),
        label: Text(s.t('addPeriod')),
        onPressed: () async {
          final last = ps.isEmpty ? 8 * 60 : ps.last.endMin;
          final fresh = Period(id: 'n${DateTime.now().microsecondsSinceEpoch}', name: '${s.t('period')} ${ps.length + 1}', startMin: last, endMin: last + 40);
          final r = await editPeriod(context, s, fresh);
          if (r == null) return;
          final candidate = [...ps, r]..sort((a, b) => a.startMin.compareTo(b.startMin));
          final conflict = _overlap(candidate);
          if (conflict != null) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(conflict)));
            return;
          }
          onChanged(candidate);
        },
      ),
    ]);
  }
}


String? _overlap(List<Period> periods) {
  for (var i = 1; i < periods.length; i++) {
    final previous = periods[i - 1];
    final current = periods[i];
    if (current.startMin < previous.endMin) {
      return 'Time conflict: "${previous.name}" (${fmt(previous.startMin)}–${fmt(previous.endMin)}) overlaps "${current.name}" (${fmt(current.startMin)}–${fmt(current.endMin)}).';
    }
  }
  return null;
}
