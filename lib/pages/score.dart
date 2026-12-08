import 'package:flutter/material.dart';
import '../bridge.dart';
import '../l10n.dart';
import '../state.dart';

import '../widgets/home_banner_ad.dart';
class ScorePage extends StatefulWidget {
  final AppState st;
  const ScorePage(this.st, {super.key});
  @override
  State<ScorePage> createState() => _ScoreState();
}

class _ScoreState extends State<ScorePage> {
  Map<String, dynamic>? _r;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Bell.score();
    if (mounted) setState(() => _r = r);
  }

  int _i(String k) {
    final v = _r?[k];
    return v is int ? v : 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.st.data.languageCode);
    final cs = Theme.of(context).colorScheme;
    final r = _r;
    final total = _i('total');
    final onTime = _i('onTime');
    final pct = total == 0 ? 0 : (onTime * 100 / total).round();
    Widget stat(String label, int v, {Color? c}) => Card(
          child: ListTile(
            dense: true,
            title: Text(label),
            trailing: Text('$v', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: c)),
          ),
        );
    final daily = (r?['daily'] is List) ? (r!['daily'] as List) : const [];
    var maxDay = 1;
    for (final e in daily) {
      if (e is Map && e['total'] is int && (e['total'] as int) > maxDay) maxDay = e['total'] as int;
    }
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'score'),
      appBar: AppBar(title: Text(s.t('score')), actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))]),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : r['error'] == true
              ? Center(child: Text(s.t('noScoreYet')))
              : ListView(padding: const EdgeInsets.all(12), children: [
                  Card(
                    color: cs.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(children: [
                        Text(s.t('scoreHeadline'), style: TextStyle(color: cs.onPrimaryContainer)),
                        const SizedBox(height: 8),
                        Text(total == 0 ? '—' : '$pct%', style: TextStyle(fontSize: 56, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                        Text('${s.t('onTime')}: $onTime / $total', style: TextStyle(color: cs.onPrimaryContainer)),
                      ]),
                    ),
                  ),
                  if (total == 0) Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(s.t('noScoreYet')))),
                  stat(s.t('observed'), total),
                  stat(s.t('onTime'), onTime, c: const Color(0xFF2E7D32)),
                  stat(widget.st.data.ur ? 'وصول ہوا، آواز کی تصدیق نہیں' : 'Receiver delivered (audio unconfirmed)', _i('receivedUnconfirmed')),
                  stat(s.t('delayedB'), _i('delayed'), c: const Color(0xFFEF6C00)),
                  stat(s.t('failedB'), _i('failed'), c: cs.error),
                  stat(s.t('lateSkipped'), _i('skipped'), c: const Color(0xFFEF6C00)),
                  stat(s.t('notifOnly'), _i('notifOnly')),
                  stat(s.t('noRecord'), _i('missed'), c: cs.error),
                  stat(s.t('upcomingB'), _i('upcoming')),
                  if (daily.isNotEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: SizedBox(
                          height: 130,
                          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            for (final e in daily)
                              if (e is Map)
                                Expanded(
                                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                                    Text('${e['ok'] ?? 0}', style: const TextStyle(fontSize: 10)),
                                    Container(
                                      margin: const EdgeInsets.symmetric(horizontal: 4),
                                      height: 80 * ((e['total'] is int ? e['total'] as int : 0) / maxDay),
                                      decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(4)),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(e['date'] is String ? (e['date'] as String).substring(8) : '', style: const TextStyle(fontSize: 10)),
                                  ]),
                                ),
                          ]),
                        ),
                      ),
                    ),
                  Padding(padding: const EdgeInsets.all(12), child: Text(s.t('scoreNote'), style: const TextStyle(fontSize: 12))),
                ]),
    );
  }
}
