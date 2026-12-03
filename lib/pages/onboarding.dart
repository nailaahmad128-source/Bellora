import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';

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
  int _start = 8 * 60;
  int _count = 6;
  int _len = 40;
  int _breakAfter = 0;
  int _breakLen = 20;
  bool _manual = true;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Widget _stepper(String label, int value, int min, int max, int step, void Function(int) on) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: value - step >= min ? () => setState(() => on(value - step)) : null),
        SizedBox(width: 34, child: Text('$value', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))),
        IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: value + step <= max ? () => setState(() => on(value + step)) : null),
      ]),
    );
  }

  Future<void> _finish() async {
    final d = widget.st.data;
    final s = S(d.ur);
    d.inst = _name.text.trim().isEmpty ? s.t('app') : _name.text.trim();
    d.type = _type;
    final base = _manual
        ? <Period>[]
        : generatePeriods(
            start: _start,
            count: _count,
            len: _len,
            breakAfter: _breakAfter,
            breakLen: _breakLen,
            periodWord: s.t('period'),
            breakWord: s.t('break'),
          );
    final days = <int, List<Period>>{};
    for (var wd = 1; wd <= 7; wd++) {
      days[wd] = clonePeriods(base);
    }
    d.profiles = [Profile(id: 'main', name: s.t('regular'), workDays: _days.toList()..sort(), days: days)];
    d.onboarded = true;
    await widget.st.save();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.st.data;
    final s = S(d.ur);
    final types = ['school', 'madrasa', 'college', 'academy', 'quran'];
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('setup')),
        actions: [
          TextButton(
            onPressed: () {
              d.ur = !d.ur;
              widget.st.save(resync: false);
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
        const SizedBox(height: 8),
        const SizedBox(height: 12),
        Text(s.t('timetableSetupMode'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(s.t('manualSetup'))),
            ButtonSegment(value: false, label: Text(s.t('quickSetup'))),
          ],
          selected: {_manual},
          onSelectionChanged: (v) => setState(() => _manual = v.first),
        ),
        if (!_manual) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(s.t('startTime')),
          trailing: OutlinedButton(
            onPressed: () async {
              final t = await showTimePicker(context: context, initialTime: TimeOfDay(hour: _start ~/ 60, minute: _start % 60));
              if (t != null) setState(() => _start = t.hour * 60 + t.minute);
            },
            child: Text(fmt(_start)),
          ),
        ),
        _stepper(s.t('periodsCount'), _count, 1, 14, 1, (v) => _count = v),
        _stepper(s.t('periodLen'), _len, 10, 120, 5, (v) => _len = v),
        _stepper(s.t('breakAfter'), _breakAfter, 0, 13, 1, (v) => _breakAfter = v),
        _stepper(s.t('breakLen'), _breakLen, 0, 60, 5, (v) => _breakLen = v),
        ],
        if (_manual)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(s.t('manualSetupHint')),
          ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _days.isEmpty ? null : _finish, child: Padding(padding: const EdgeInsets.all(12), child: Text(s.t('finish')))),
      ]),
    );
  }
}
