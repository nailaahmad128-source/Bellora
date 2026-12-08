import 'package:flutter/material.dart';
import '../bridge.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'oem_guides.dart';

import '../widgets/home_banner_ad.dart';
class HealthPage extends StatefulWidget {
  final AppState st;
  const HealthPage(this.st, {super.key});
  @override
  State<HealthPage> createState() => _HealthState();
}

class _HealthState extends State<HealthPage> with WidgetsBindingObserver {
  Map<String, dynamic> _h = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final h = await Bell.health();
    if (mounted) {
      setState(() {
        _h = h;
        _loading = false;
      });
    }
  }

  String _dt(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dateStr(t)} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Widget _row(S s, bool? ok, String title, {String? sub, String? fix}) {
    final cs = Theme.of(context).colorScheme;
    final Widget icon = ok == true
        ? const Icon(Icons.check_circle, color: Color(0xFF2E7D32))
        : (ok == false ? Icon(Icons.error, color: cs.error) : Icon(Icons.info_outline, color: cs.outline));
    return Card(
      child: ListTile(
        leading: icon,
        title: Text(title),
        subtitle: sub == null ? null : Text(sub),
        trailing: (fix != null && ok == false) ? TextButton(onPressed: () => Bell.openSetting(fix), child: Text(s.t('fix'))) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final rows = <Widget>[];

    if (_loading) {
      rows.add(const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())));
    } else if (_h['error'] == true) {
      rows.add(_row(s, false, s.t('noRules')));
    } else {
      final hasRules = _h['hasRules'] == true;
      rows.add(_row(s, hasRules, hasRules ? s.t('okTxt') : s.t('noRules'), sub: s.t('autoBells')));
      rows.add(_row(s, _h['exact'] == true, s.t('exactAlarm'), fix: 'exact'));
      rows.add(_row(s, _h['notif'] == true, s.t('notifications'), fix: 'notif'));
      rows.add(_row(s, _h['battery'] == true, s.t('batteryOpt'), fix: 'battery'));
      rows.add(_row(s, _h['bgRestricted'] != true, s.t('bgRestricted'), fix: 'details'));
      rows.add(_row(s, _h['dndBlocksAlarms'] != true, s.t('dnd'), fix: 'sound'));
      final vol = _h['alarmVol'];
      final volMax = _h['alarmVolMax'];
      if (vol is int && volMax is int) {
        rows.add(_row(s, vol > 0, s.t('alarmVolume'), sub: '$vol / $volMax', fix: 'sound'));
      }
      final sched = _h['scheduled'];
      final next = _h['next'];
      rows.add(_row(s, (sched is int && sched > 0) || next == null, s.t('scheduledAlarms'), sub: next == null ? s.t('noBellsPlanned') : '$sched'));
      if (next is Map && next['at'] is int) {
        final reg = next['registered'];
        rows.add(_row(s, reg is bool ? reg : null, s.t('nextBellReg'), sub: '${_dt(next['at'] as int)}  ${next['title'] ?? ''}\n${reg == true ? s.t('nextRegistered') : (reg == false ? s.t('nextNotRegistered') : '')}'));
      }
      final lr = _h['lastRenew'];
      if (lr is int) {
        final rs = (_h['lastReason'] ?? '').toString();
        final key = 'reason_$rs';
        final label = s.t(key) == key ? rs : s.t(key);
        rows.add(_row(s, lr > 0 ? true : null, s.t('lastRenew'), sub: lr > 0 ? '${_dt(lr)}  ($label)' : s.t('never')));
      }
      final le = _h['lastEvent'];
      if (le is Map && le['at'] is int) {
        final state = (le['state'] ?? '').toString();
        final delay = le['delay'];
        final bad = state == 'fail';
        rows.add(_row(s, !bad, s.t('lastBell'), sub: '${_dt(le['at'] as int)}\n${s.t('st_$state')}${delay is int && delay > 0 ? '  •  ${s.n('delaySec', delay)}' : ''}'));
      } else {
        rows.add(_row(s, null, s.t('lastBell'), sub: s.t('never')));
      }
      final audio = _h['audio'];
      if (audio is Map) {
        for (final slot in kSlots) {
          final a = audio[slot];
          if (a is Map) {
            final custom = a['custom'] == true;
            final ms = a['ms'];
            rows.add(_row(s, a['ok'] == true, '${s.t('audioFiles')}: ${s.t('slot_$slot')}',
                sub: custom ? (ms is int && ms > 0 ? '${(ms / 1000).toStringAsFixed(1)} ${s.t('secShort')}' : s.t('importFailed')) : s.t('defaultSound')));
          }
        }
      }

      final g = guideFor((_h['manufacturer'] ?? '').toString());
      final guideText = (d.ur ? g.ur : g.en).isEmpty ? s.t('generalGuide') : (d.ur ? g.ur : g.en);
      rows.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${s.t('deviceGuide')}: ${g.name} ${(_h['model'] ?? '').toString()}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(guideText),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              OutlinedButton(onPressed: () => Bell.openSetting('battery'), child: Text(s.t('batteryOpt'))),
              if (g.hasAutostart) OutlinedButton(onPressed: () => Bell.openSetting('autostart'), child: Text(s.t('autostartBtn'))),
            ]),
          ]),
        ),
      ));
    }

    rows.add(Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.t('limitsTitle'), style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(s.t('limitsText')),
        ]),
      ),
    ));

    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'health'),
      appBar: AppBar(title: Text(s.t('healthTitle')), actions: [IconButton(tooltip: s.t('refresh'), icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: ListView(padding: const EdgeInsets.all(12), children: rows),
    );
  }
}
