import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'period_editor.dart';

import '../widgets/home_banner_ad.dart';
class TimetablePage extends StatefulWidget {
  final AppState st;
  final Profile profile;
  const TimetablePage(this.st, this.profile, {super.key});
  @override
  State<TimetablePage> createState() => _TimetableState();
}

class _TimetableState extends State<TimetablePage> {
  int day = DateTime.now().weekday;

  Future<void> _generateTimetable() async {
    final st = widget.st;
    final s = S(st.data.languageCode);
    final startCtrl = TextEditingController(text: '08:00');
    final countCtrl = ValueNotifier<int>(8);
    final lengthCtrl = TextEditingController(text: '40');
    final breakAfterCtrl = ValueNotifier<int>(4);
    final breakLengthCtrl = TextEditingController(text: '20');
    TimeOfDay start = const TimeOfDay(hour: 8, minute: 0);

    final result = await showDialog<Map<String, int>?>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (dialogContext, setDialogState) {
        return AlertDialog(
          title: Text(s.t('generatorTitle')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.t('generatorHelp')),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text('${s.t('firstStart')}: ${start.format(dialogContext)}'),
                onPressed: () async {
                  final picked = await showTimePicker(context: dialogContext, initialTime: start);
                  if (picked != null) setDialogState(() => start = picked);
                },
              ),
              const SizedBox(height: 10),
              TextField(controller: lengthCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('periodMinutes'))),
              const SizedBox(height: 10),
              ValueListenableBuilder<int>(valueListenable: countCtrl, builder: (_, value, __) => DropdownButtonFormField<int>(
                value: value,
                decoration: InputDecoration(labelText: s.t('periodCount')),
                items: [for (int n = 1; n <= 16; n++) DropdownMenuItem(value: n, child: Text('$n'))],
                onChanged: (v) { if (v != null) { countCtrl.value = v; if (breakAfterCtrl.value >= v) breakAfterCtrl.value = v > 1 ? v - 1 : 0; } },
              )),
              const SizedBox(height: 10),
              ValueListenableBuilder<int>(valueListenable: breakAfterCtrl, builder: (_, value, __) => DropdownButtonFormField<int>(
                value: value,
                decoration: InputDecoration(labelText: s.t('breakAfterPeriod')),
                items: [DropdownMenuItem(value: 0, child: Text(s.t('noBreak'))), for (int n = 1; n < countCtrl.value; n++) DropdownMenuItem(value: n, child: Text('$n'))],
                onChanged: (v) { if (v != null) breakAfterCtrl.value = v; },
              )),
              const SizedBox(height: 10),
              TextField(controller: breakLengthCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('breakMinutes'))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(s.t('cancel'))),
            FilledButton(onPressed: () {
              final len = int.tryParse(lengthCtrl.text.trim());
              final breakLen = int.tryParse(breakLengthCtrl.text.trim());
              if (len == null || len < 5 || len > 240 || breakLen == null || breakLen < 0 || breakLen > 180) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('generatorInvalid'))));
                return;
              }
              Navigator.pop(dialogContext, {
                'start': start.hour * 60 + start.minute,
                'count': countCtrl.value,
                'length': len,
                'breakAfter': breakAfterCtrl.value,
                'breakLength': breakLen,
              });
            }, child: Text(s.t('generate'))),
          ],
        );
      }),
    );
    startCtrl.dispose();
    lengthCtrl.dispose();
    breakLengthCtrl.dispose();
    countCtrl.dispose();
    breakAfterCtrl.dispose();
    if (result == null || !mounted) return;

    final existing = widget.profile.forDay(day);
    if (existing.isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(s.t('replaceDayTitle')),
          content: Text(s.t('replaceDayHelp')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('replace'))),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    final generated = generatePeriods(
      start: result['start']!, count: result['count']!, len: result['length']!,
      breakAfter: result['breakAfter']!, breakLen: result['breakLength']!,
      periodWord: s.t('period'), breakWord: s.t('break'),
    );
    widget.profile.days[day] = generated;
    await st.save();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('generatedDone'))));
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final p = widget.profile;
    final s = S(st.data.languageCode);
    final ps = p.forDay(day);
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'timetable'),
      appBar: AppBar(
        title: Text(p.name),
        actions: [
          IconButton(
            tooltip: s.t('generatorTitle'),
            icon: const Icon(Icons.auto_awesome),
            onPressed: _generateTimetable,
          ),
          IconButton(
            tooltip: s.t('copyAll'),
            icon: const Icon(Icons.copy_all),
            onPressed: () async {
              for (final wd in p.workDays) {
                if (wd == day) continue;
                p.days[wd] = clonePeriods(ps);
              }
              await st.save();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s.t('copied'))));
            },
          ),
        ],
      ),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8), children: [
            for (var wd = 1; wd <= 7; wd++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(label: Text(s.day(wd)), selected: day == wd, onSelected: (_) => setState(() => day = wd)),
              ),
          ]),
        ),
        SwitchListTile(
          title: Text(s.t('workingDay')),
          value: p.workDays.contains(day),
          onChanged: (v) async {
            if (v) {
              if (!p.workDays.contains(day)) p.workDays.add(day);
            } else {
              p.workDays.remove(day);
            }
            await st.save();
            setState(() {});
          },
        ),
        Expanded(
          child: PeriodListView(
            s: s,
            periods: ps,
            onChanged: (l) async {
              p.days[day] = l;
              await st.save();
              setState(() {});
            },
          ),
        ),
      ]),
    );
  }
}
