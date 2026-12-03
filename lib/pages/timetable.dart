import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'period_editor.dart';

class TimetablePage extends StatefulWidget {
  final AppState st;
  final Profile profile;
  const TimetablePage(this.st, this.profile, {super.key});
  @override
  State<TimetablePage> createState() => _TimetableState();
}

class _TimetableState extends State<TimetablePage> {
  int day = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final p = widget.profile;
    final s = S(st.data.languageCode);
    final ps = p.forDay(day);
    return Scaffold(
      appBar: AppBar(
        title: Text(p.name),
        actions: [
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
