import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import '../bridge.dart';
import '../engine.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';
import 'health.dart';
import 'settings.dart';
import 'profiles.dart';
import 'onboarding.dart';
import '../widgets/home_banner_ad.dart';

const _kBlueGrey = Color(0xFF455A64);
const _kTeal = Color(0xFF00796B);

String? _holidayTitle(AppData d, DateTime date) {
  final ds = dateStr(date);
  for (final h in d.holidays) {
    if (ds.compareTo(h.from) >= 0 && ds.compareTo(h.to) <= 0) return h.title;
  }
  return null;
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color arc;
  _RingPainter(this.progress, this.track, this.arc);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(10, 10, size.width - 20, size.height - 20);
    final tp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = track;
    final ap = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..color = arc;
    final p = progress < 0 ? 0.0 : (progress > 1 ? 1.0 : progress);
    canvas.drawArc(rect, 0, math.pi * 2, false, tp);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * p, false, ap);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress || old.arc != arc || old.track != track;
}

class HomePage extends StatefulWidget {
  final AppState st;
  const HomePage(this.st, {super.key});
  @override
  State<HomePage> createState() => _HomeState();
}

class _HomeState extends State<HomePage> with WidgetsBindingObserver {
  Timer? _t;
  Map<String, dynamic> _h = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.st.addListener(_onData);
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    _health();
  }

  @override
  void dispose() {
    _t?.cancel();
    widget.st.removeListener(_onData);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onData() {
    Future.delayed(const Duration(milliseconds: 800), _health);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _health();
      widget.st.sync();
    }
  }

  Future<void> _health() async {
    final h = await Bell.health();
    if (mounted) setState(() => _h = h);
  }

  int _issues() {
    if (_h.isEmpty || _h['error'] == true) return 0;
    var n = 0;
    for (final k in ['exact', 'notif', 'battery']) {
      if (_h[k] == false) n++;
    }
    if (_h['bgRestricted'] == true) n++;
    if (_h['dndBlocksAlarms'] == true) n++;
    final v = _h['alarmVol'];
    if (v is int && v == 0) n++;
    return n;
  }

  String _hms(int sec) {
    if (sec < 0) sec = 0;
    final h = sec ~/ 3600;
    final m = (sec % 3600) ~/ 60;
    final x = sec % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = x.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  String _nextBellText(S s) {
    final n = _h['next'];
    if (n is! Map) return '';
    final at = n['at'];
    if (at is! int) return '';
    final t = DateTime.fromMillisecondsSinceEpoch(at);
    final now = DateTime.now();
    final sameDay = t.year == now.year && t.month == now.month && t.day == now.day;
    final tm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final isTomorrow = t.year == tomorrow.year && t.month == tomorrow.month && t.day == tomorrow.day;
    final day = sameDay ? '' : (isTomorrow ? '${s.t('tomorrow')} ' : '${dateStr(t)} ');
    return '$day$tm  ${n['title'] ?? ''}';
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final d = st.data;
    final s = S(d.languageCode);
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final nowSec = now.hour * 3600 + now.minute * 60 + now.second;
    final ps = periodsForDate(d, now);
    final ov = overrideOn(d, now);
    final ht = _holidayTitle(d, now);

    Period? cur;
    Period? next;
    for (final p in ps) {
      if (nowSec >= p.startMin * 60 && nowSec < p.endMin * 60) {
        cur ??= p;
      } else if (p.startMin * 60 > nowSec && next == null) {
        next = p;
      }
    }

    String status = '';
    String sub = '';
    Color color = _kBlueGrey;
    double progress = 0;
    int left = 0;
    var showTimer = false;
    if (ht != null) {
      status = ht.isEmpty ? s.t('holiday') : ht;
      color = _kTeal;
    } else if (ov != null && ov.off) {
      status = s.t('noBellsThisDay');
    } else if (ps.isEmpty) {
      status = s.t('notWorking');
    } else if (cur != null) {
      status = cur.name;
      color = Color(cur.color);
      final total = (cur.endMin - cur.startMin) * 60;
      left = cur.endMin * 60 - nowSec;
      progress = total <= 0 ? 0 : 1 - left / total;
      sub = '${fmt(cur.startMin)} - ${fmt(cur.endMin)}';
      showTimer = true;
    } else if (next != null) {
      status = s.t('freeUntil');
      left = next.startMin * 60 - nowSec;
      sub = '${s.t('next')}: ${next.name} ${fmt(next.startMin)}';
      showTimer = true;
    } else {
      status = s.t('dayOver');
    }
    if (!d.enabled) {
      sub = s.t('allOff');
    }

    final clock = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final issues = _issues();
    final nextBell = _nextBellText(s);

    return Scaffold(
      appBar: AppBar(
        title: Text(d.inst.isEmpty ? s.t('app') : d.inst, style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: s.t('settings'),
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(st))),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [color, Color.lerp(color, Colors.black, 0.35)!]),
            boxShadow: [BoxShadow(color: color.withAlpha(90), blurRadius: 24, offset: const Offset(0, 10))],
          ),
          child: Column(children: [
            Text(
              clock,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w300,
                letterSpacing: 3,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              s.t('currentTime'),
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: 220,
              height: 220,
              child: CustomPaint(
                painter: _RingPainter(showTimer ? progress : 0, Colors.white24, Colors.white),
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (showTimer) ...[
                      Text(_hms(left), style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w300, fontFeatures: [FontFeature.tabularFigures()])),
                      Text(s.t('remaining'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ] else
                      const Icon(Icons.notifications_active_rounded, color: Colors.white, size: 64),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween<double>(begin: 0.92, end: 1).animate(a), child: c)),
              child: Text(status, key: ValueKey(status), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
            ),
            if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
            if (ov != null && !ov.off && ht == null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Chip(avatar: const Icon(Icons.edit_calendar, size: 16), label: Text(s.t('tempToday'))),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        if (issues > 0)
          Card(
            color: cs.errorContainer,
            child: ListTile(
              leading: Icon(Icons.warning_amber_rounded, color: cs.error),
              title: Text(s.n('issues', issues), style: TextStyle(color: cs.onErrorContainer)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HealthPage(st))).then((_) => _health()),
            ),
          ),
        if (nextBell.isNotEmpty && d.enabled)
          Card(
            child: ListTile(
              leading: const Icon(Icons.alarm_on_rounded),
              title: Text(s.t('nextBell')),
              subtitle: Text(nextBell),
            ),
          ),
        Card(
          child: SwitchListTile(
            secondary: const Icon(Icons.notifications_active),
            title: Text(s.t('autoBells')),
            value: d.enabled,
            onChanged: (v) {
              d.enabled = v;
              st.save();
            },
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_month_rounded),
          label: Padding(
            padding: const EdgeInsets.all(10),
            child: Text(s.t('manageTimetable')),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProfilesPage(st)),
          ),
        ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          icon: const Icon(Icons.restart_alt_rounded),
          style: OutlinedButton.styleFrom(foregroundColor: cs.error),
          label: Padding(
            padding: const EdgeInsets.all(10),
            child: Text(s.t('resetEntireApp')),
          ),
          onPressed: () async {
            final yes = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(s.t('resetEntireApp')),
                content: Text(s.t('resetEntireAppConfirm')),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(s.t('cancel')),
                  ),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: cs.error,
                      foregroundColor: cs.onError,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(s.t('reset')),
                  ),
                ],
              ),
            );
            if (yes == true) {
              await st.resetEverything();
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => OnboardingPage(st)),
                (route) => false,
              );
            }
          },
        ),
        if (ps.isNotEmpty) ...[
          Padding(padding: const EdgeInsets.fromLTRB(8, 12, 8, 4), child: Text(s.t('today'), style: const TextStyle(fontWeight: FontWeight.bold))),
          Card(
            child: Column(children: [
              for (final p in ps)
                ListTile(
                  dense: true,
                  leading: CircleAvatar(radius: 8, backgroundColor: Color(p.color)),
                  title: Text(p.name, style: TextStyle(fontWeight: identical(p, cur) ? FontWeight.bold : FontWeight.normal, decoration: p.endMin * 60 <= nowSec ? TextDecoration.lineThrough : null)),
                  subtitle: Text('${fmt(p.startMin)} - ${fmt(p.endMin)}'),
                  trailing: identical(p, cur) ? Chip(label: Text(s.t('nowTag'))) : null,
                ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.notifications),
          label: Padding(padding: const EdgeInsets.all(10), child: Text(s.t('manualBell'))),
          onPressed: () => Bell.ring('start', s.t('manualBell'), d.inst),
        ),
      ]),
      bottomNavigationBar: const BelloraHomeBannerAd(placement: 'home'),
    );
  }
}
