import 'dart:async';
import 'package:flutter/material.dart';
import '../bridge.dart';
import '../l10n.dart';
import '../models.dart';
import '../state.dart';

import '../widgets/home_banner_ad.dart';
class SoundsPage extends StatefulWidget {
  final AppState st;
  const SoundsPage(this.st, {super.key});
  @override
  State<SoundsPage> createState() => _SoundsState();
}

class _SoundsState extends State<SoundsPage> {
  Timer? _stopTimer;

  @override
  void dispose() {
    _stopTimer?.cancel();
    Bell.stopPreview();
    super.dispose();
  }

  Future<void> _import(String slot) async {
    final d = widget.st.data;
    final s = S(d.languageCode);
    final r = await Bell.pickSound(slot);
    if (r == null) return;
    if (r.containsKey('error')) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${s.t('importFailed')}: ${r['error']}')));
      return;
    }
    d.sound.paths[slot] = r['path']!;
    d.sound.names[slot] = r['name']!;
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _reset(String slot) async {
    final d = widget.st.data;
    d.sound.paths.remove(slot);
    d.sound.names.remove(slot);
    await Bell.clearSound(slot);
    await widget.st.save();
    if (mounted) setState(() {});
  }

  Future<void> _preview(String slot) async {
    final sc = widget.st.data.sound;
    await Bell.preview(slot, sc.paths[slot] ?? '', sc.volume);
    _stopTimer?.cancel();
    if (sc.maxSec > 0) _stopTimer = Timer(Duration(seconds: sc.maxSec), Bell.stopPreview);
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.st;
    final d = st.data;
    final sc = d.sound;
    final s = S(d.languageCode);
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'sounds'),
      appBar: AppBar(title: Text(s.t('sounds'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Padding(padding: const EdgeInsets.all(8), child: Text(s.t('soundsHelp'), style: const TextStyle(fontSize: 13))),
        for (final slot in kSlots)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.notifications_active_outlined),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s.t('slot_$slot'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                  IconButton(tooltip: s.t('preview'), icon: const Icon(Icons.play_circle_fill), onPressed: () => _preview(slot)),
                  IconButton(
                    tooltip: s.t('stop'),
                    icon: const Icon(Icons.stop_circle_outlined),
                    onPressed: () {
                      _stopTimer?.cancel();
                      Bell.stopPreview();
                    },
                  ),
                ]),
                Text(sc.paths[slot] == null ? s.t('defaultSound') : (sc.names[slot] ?? 'MP3'), style: const TextStyle(fontSize: 13)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  FilledButton.tonalIcon(icon: const Icon(Icons.audio_file), label: Text(s.t('importMp3')), onPressed: () => _import(slot)),
                  if (sc.paths[slot] != null) TextButton(onPressed: () => _reset(slot), child: Text(s.t('reset'))),
                ]),
              ]),
            ),
          ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${s.t('volume')}: ${sc.volume}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              Slider(
                value: sc.volume.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                label: '${sc.volume}',
                onChanged: (v) => setState(() => sc.volume = v.round()),
                onChangeEnd: (_) => st.save(),
              ),
              const SizedBox(height: 8),
              Text(s.t('maxDuration'), style: const TextStyle(fontWeight: FontWeight.bold)),
              Wrap(spacing: 8, children: [
                for (final v in [0, 5, 10, 20, 30, 60])
                  ChoiceChip(
                    label: Text(v == 0 ? s.t('fullFile') : '$v ${s.t('secShort')}'),
                    selected: sc.maxSec == v,
                    onSelected: (_) async {
                      sc.maxSec = v;
                      await st.save();
                      if (mounted) setState(() {});
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              Text(s.t('warnMinutes'), style: const TextStyle(fontWeight: FontWeight.bold)),
              Wrap(spacing: 8, children: [
                for (final v in [1, 2, 3, 5])
                  ChoiceChip(
                    label: Text('$v'),
                    selected: sc.warnMin == v,
                    onSelected: (_) async {
                      sc.warnMin = v;
                      await st.save();
                      if (mounted) setState(() {});
                    },
                  ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.vibration),
                title: Text(s.t('vibration')),
                subtitle: Text(s.t('vibrationHelp')),
                value: sc.vibration,
                onChanged: (v) async {
                  sc.vibration = v;
                  await st.save();
                  if (mounted) setState(() {});
                },
              ),
              const SizedBox(height: 8),
              Text(s.t('repeatAfterStop'), style: const TextStyle(fontWeight: FontWeight.bold)),
              Wrap(spacing: 8, children: [
                for (final v in [0, 1, 2])
                  ChoiceChip(
                    label: Text(v == 0 ? s.t('noRepeat') : '${s.t('repeatAfter')} $v ${s.t('minShort')}'),
                    selected: sc.repeatMin == v,
                    onSelected: (_) async {
                      sc.repeatMin = v;
                      await st.save();
                      if (mounted) setState(() {});
                    },
                  ),
              ]),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(s.t('boostVol')),
                subtitle: Text(s.t('boostHelp')),
                value: sc.boost,
                onChanged: (v) async {
                  sc.boost = v;
                  await st.save();
                  if (mounted) setState(() {});
                },
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
