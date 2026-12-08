import 'package:flutter/material.dart';
import '../engine.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'period_editor.dart';

import '../widgets/home_banner_ad.dart';
class HolidaysPage extends StatefulWidget {
  final AppState st;
  const HolidaysPage(this.st, {super.key});
  @override
  State<HolidaysPage> createState() => _HolidaysState();
}

class _HolidaysState extends State<HolidaysPage> {
  Future<void> _addHoliday() async {
    final s = S(widget.st.data.languageCode);
    final now = DateTime.now();
    final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 5));
    if (r == null || !mounted) return;
    final title = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('addHoliday')),
        content: TextField(controller: title, decoration: InputDecoration(labelText: s.t('holidayName'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    widget.st.data.holidays.add(DateRange(id: 'h${DateTime.now().microsecondsSinceEpoch}', from: dateStr(r.start), to: dateStr(r.end), title: title.text.trim()));
    widget.st.data.holidays.sort((a, b) => a.from.compareTo(b.from));
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _addOverride() async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final now = DateTime.now();
    final date = await showDatePicker(context: context, initialDate: now, firstDate: DateTime(now.year, now.month, now.day), lastDate: DateTime(now.year + 2));
    if (date == null || !mounted) return;
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(title: Text(dateStr(date)), children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'off'), child: Text(s.t('noBellsThisDay'))),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'custom'), child: Text(s.t('customDay'))),
      ]),
    );
    if (choice == null) return;
    final ds = dateStr(date);
    d.overrides.removeWhere((o) => o.date == ds);
    if (choice == 'off') {
      d.overrides.add(DayOverride(date: ds, off: true));
    } else {
      final base = clonePeriods(periodsForDate(d, date));
      final o = DayOverride(date: ds, periods: base);
      d.overrides.add(o);
      await widget.st.save();
      if (!mounted) return;
      await _editOverride(o);
      return;
    }
    d.overrides.sort((a, b) => a.date.compareTo(b.date));
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _editOverride(DayOverride o) async {
    final st = widget.st;
    final s = S(st.data.languageCode);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StatefulBuilder(builder: (ctx, setS) {
          return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'holidays'),
            appBar: AppBar(title: Text('${s.t('customDay')} ${o.date}')),
            body: PeriodListView(
              s: s,
              periods: o.periods ?? [],
              onChanged: (l) async {
                o.periods = l;
                await st.save();
                setS(() {});
              },
            ),
          );
        }),
      ),
    );
    st.data.overrides.sort((a, b) => a.date.compareTo(b.date));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final d = st.data;
    final s = S(d.languageCode);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'holidays'),
        appBar: AppBar(
          title: Text(s.t('holidays')),
          bottom: TabBar(tabs: [Tab(text: s.t('holidays')), Tab(text: s.t('tempDays'))]),
        ),
        body: TabBarView(children: [
          ListView(padding: const EdgeInsets.all(12), children: [
            if (d.holidays.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(s.t('noHolidays')))),
            for (final h in d.holidays)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.beach_access),
                  title: Text(h.title.isEmpty ? s.t('holiday') : h.title),
                  subtitle: Text(h.from == h.to ? h.from : '${h.from} → ${h.to}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      d.holidays.remove(h);
                      await st.save();
                      setState(() {});
                    },
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(icon: const Icon(Icons.add), label: Text(s.t('addHoliday')), onPressed: _addHoliday),
          ]),
          ListView(padding: const EdgeInsets.all(12), children: [
            Padding(padding: const EdgeInsets.all(8), child: Text(s.t('tempHelp'), style: const TextStyle(fontSize: 13))),
            for (final o in d.overrides)
              Card(
                child: ListTile(
                  leading: Icon(o.off ? Icons.notifications_off : Icons.edit_calendar),
                  title: Text(o.date),
                  subtitle: Text(o.off ? s.t('noBellsThisDay') : s.t('customDay')),
                  onTap: o.off ? null : () => _editOverride(o),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      d.overrides.remove(o);
                      await st.save();
                      setState(() {});
                    },
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(icon: const Icon(Icons.add), label: Text(s.t('addTempDay')), onPressed: _addOverride),
          ]),
        ]),
      ),
    );
  }
}
