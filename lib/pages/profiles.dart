import 'package:flutter/material.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'timetable.dart';

import '../widgets/home_banner_ad.dart';
class ProfilesPage extends StatefulWidget {
  final AppState st;
  const ProfilesPage(this.st, {super.key});
  @override
  State<ProfilesPage> createState() => _ProfilesState();
}

class _ProfilesState extends State<ProfilesPage> {
  String _range(Profile p) => (p.from != null && p.to != null) ? '${p.from} → ${p.to}' : '';

  Future<void> _pickRange(Profile p) async {
    final now = DateTime.now();
    final init = DateTimeRange(start: p.from != null ? parseDate(p.from!) : now, end: p.to != null ? parseDate(p.to!) : now.add(const Duration(days: 30)));
    final r = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 5), initialDateRange: init);
    if (r == null) return;
    p.from = dateStr(r.start);
    p.to = dateStr(r.end);
    await widget.st.save();
    setState(() {});
  }

  Future<void> _edit(Profile p) async {
    final s = S(widget.st.data.languageCode);
    final name = TextEditingController(text: p.name);
    final days = {...p.workDays};
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: Text(s.t('edit')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: name, decoration: InputDecoration(labelText: s.t('name'))),
              const SizedBox(height: 12),
              Text(s.t('workDays')),
              Wrap(spacing: 6, children: [
                for (var wd = 1; wd <= 7; wd++)
                  FilterChip(
                    label: Text(s.day(wd)),
                    selected: days.contains(wd),
                    onSelected: (v) => setS(() {
                      if (v) {
                        days.add(wd);
                      } else {
                        days.remove(wd);
                      }
                    }),
                  ),
              ]),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
            FilledButton(
              onPressed: () {
                p.name = name.text.trim().isEmpty ? p.name : name.text.trim();
                p.workDays = days.toList()..sort();
                Navigator.pop(ctx);
              },
              child: Text(s.t('save')),
            ),
          ],
        );
      }),
    );
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _duplicate(Profile source) async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final name = TextEditingController(text: '${source.name} ${s.t('copySuffix')}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('duplicateProfile')),
        content: TextField(controller: name, decoration: InputDecoration(labelText: s.t('name')), autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('save'))),
        ],
      ),
    );
    name.dispose();
    if (ok != true) return;
    final copy = Profile.fromJson({
      ...source.toJson(),
      'id': 'p${DateTime.now().microsecondsSinceEpoch}',
      'name': name.text.trim().isEmpty ? '${source.name} ${s.t('copySuffix')}' : name.text.trim(),
      'kind': 'shift',
      'from': '',
      'to': '',
      'priority': 0,
      'enabled': true,
    });
    d.profiles.add(copy);
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _add() async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final name = TextEditingController();
    String kind = 'shift';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: Text(s.t('addProfile')),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: name, decoration: InputDecoration(labelText: s.t('name'))),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final k in ['regular', 'shift', 'ramadan', 'exam']) ChoiceChip(label: Text(s.t('kind_$k')), selected: kind == k, onSelected: (_) => setS(() => kind = k)),
            ]),
            const SizedBox(height: 8),
            Text(s.t('kind_${kind}_help'), style: const TextStyle(fontSize: 12)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('save'))),
          ],
        );
      }),
    );
    if (ok != true) return;
    final base = d.mainProfile;
    final id = 'p${DateTime.now().microsecondsSinceEpoch}';
    final nm = name.text.trim().isEmpty ? s.t('kind_$kind') : name.text.trim();
    final p = base != null ? base.copy(id, nm, kind) : Profile(id: id, name: nm, kind: kind);
    if (p.ranged) {
      final now = DateTime.now();
      p.from = dateStr(now);
      p.to = dateStr(now.add(const Duration(days: 30)));
    }
    d.profiles.add(p);
    await widget.st.save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final d = st.data;
    final s = S(d.languageCode);
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'profiles'),
      appBar: AppBar(title: Text(s.t('profiles'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Padding(padding: const EdgeInsets.all(8), child: Text(s.t('profilesHelp'), style: const TextStyle(fontSize: 13))),
        for (final p in d.profiles)
          Card(
            child: Column(children: [
              ListTile(
                leading: Icon(p.kind == 'exam' ? Icons.edit_note : (p.kind == 'ramadan' ? Icons.nights_stay : (p.kind == 'shift' ? Icons.swap_horiz : Icons.school))),
                title: Text(p.name),
                subtitle: Text('${s.t('kind_${p.kind}')}${p.ranged ? '  •  ${_range(p)}' : ''}'),
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => TimetablePage(st, p)));
                  if (mounted) setState(() {});
                },
                trailing: Switch(
                  value: p.enabled,
                  onChanged: (v) async {
                    p.enabled = v;
                    await st.save();
                    setState(() {});
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  if (p.ranged) TextButton.icon(icon: const Icon(Icons.date_range), label: Text(s.t('dates')), onPressed: () => _pickRange(p)),
                  if (!p.ranged) IconButton(tooltip: s.t('duplicateProfile'), icon: const Icon(Icons.copy), onPressed: () => _duplicate(p)),
                  TextButton.icon(icon: const Icon(Icons.edit), label: Text(s.t('edit')), onPressed: () => _edit(p)),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline),
                    label: Text(s.t('delete')),
                    onPressed: d.profiles.where((x) => !x.ranged).length <= 1 && !p.ranged
                        ? null
                        : () async {
                            d.profiles.remove(p);
                            await st.save();
                            setState(() {});
                          },
                  ),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 80),
      ]),
      floatingActionButton: FloatingActionButton.extended(icon: const Icon(Icons.add), label: Text(s.t('addProfile')), onPressed: _add),
    );
  }
}
