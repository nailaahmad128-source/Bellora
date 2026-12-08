import 'package:flutter/material.dart';
import '../l10n.dart';
import '../state.dart';
import 'backup.dart';
import 'health.dart';
import 'holidays.dart';
import 'profiles.dart';
import 'score.dart';
import 'sounds.dart';

import '../widgets/home_banner_ad.dart';
class SettingsPage extends StatefulWidget {
  final AppState st;
  const SettingsPage(this.st, {super.key});
  @override
  State<SettingsPage> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsPage> {
  void _go(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _editInst() async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final c = TextEditingController(text: d.inst);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('institution')),
        content: TextField(controller: c, decoration: InputDecoration(labelText: s.t('instName'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    d.inst = c.text.trim();
    await widget.st.save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final d = st.data;
    final s = S(d.languageCode);
    Widget tile(IconData i, String t, String sub, VoidCallback f) =>
        Card(child: ListTile(leading: Icon(i), title: Text(t), subtitle: Text(sub), trailing: const Icon(Icons.chevron_right), onTap: f));
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'settings'),
      appBar: AppBar(title: Text(s.t('settings'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        tile(Icons.calendar_month, s.t('manageTimetable'), s.t('timetablesSub'), () => _go(ProfilesPage(st))),
        tile(Icons.music_note, s.t('sounds'), s.t('soundsSub'), () => _go(SoundsPage(st))),
        Card(child: ListTile(
          leading: const Icon(Icons.translate),
          title: Text(s.t('language')),
          subtitle: Text(S.supported[d.languageCode] ?? 'English'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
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
              await st.save(resync: false);
              if (mounted) setState(() {});
            }
          },
        )),
        Card(child: ListTile(
          leading: const Icon(Icons.school),
          title: Text(s.t('institution')),
          subtitle: Text(d.inst),
          onTap: _editInst,
        )),
        const SizedBox(height: 8),
        Card(
          child: ExpansionTile(
            leading: const Icon(Icons.tune),
            title: Text(s.t('moreSettings')),
            subtitle: Text(s.t('moreSettingsSub')),
            children: [
              ListTile(leading: const Icon(Icons.beach_access), title: Text(s.t('holidays')), subtitle: Text(s.t('holidaysSub')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(HolidaysPage(st))),
              ListTile(leading: const Icon(Icons.health_and_safety), title: Text(s.t('healthTitle')), subtitle: Text(s.t('healthSub')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(HealthPage(st))),
              ListTile(leading: const Icon(Icons.insights), title: Text(s.t('score')), subtitle: Text(s.t('scoreSub')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(ScorePage(st))),
              ListTile(leading: const Icon(Icons.backup), title: Text(s.t('backup')), subtitle: Text(s.t('backupSub')), trailing: const Icon(Icons.chevron_right), onTap: () => _go(BackupPage(st))),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.t('appearance'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(value: 0, label: Text(s.t('themeSystem'))),
                      ButtonSegment(value: 1, label: Text(s.t('themeLight'))),
                      ButtonSegment(value: 2, label: Text(s.t('themeDark'))),
                    ],
                    selected: {d.theme},
                    onSelectionChanged: (v) {
                      d.theme = v.first;
                      st.save(resync: false);
                      setState(() {});
                    },
                  ),
                ]),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.all(16), child: Center(child: Text('${s.t('app')} ${s.t('version')} 1.0.1', style: const TextStyle(fontSize: 12)))),
      ]),
    );
  }
}
