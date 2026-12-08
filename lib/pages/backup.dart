import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../bridge.dart';
import '../l10n.dart';
import '../state.dart';

import '../widgets/home_banner_ad.dart';
class BackupPage extends StatefulWidget {
  final AppState st;
  const BackupPage(this.st, {super.key});
  @override
  State<BackupPage> createState() => _BackupState();
}

class _BackupState extends State<BackupPage> {
  S get _s => S(widget.st.data.languageCode);

  void _msg(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  String _json() => const JsonEncoder.withIndent(' ').convert(widget.st.backupJson());

  Future<void> _export() async {
    final now = DateTime.now();
    final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final ok = await Bell.exportBackup('bellora-backup-$stamp.json', _json());
    _msg(ok ? _s.t('backupSaved') : _s.t('backupFailed'));
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _json()));
    _msg(_s.t('copiedText'));
  }

  Future<bool> _confirm() async {
    final s = _s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(s.t('restoreConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('restoreBtn'))),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _restore(String text) async {
    if (!await _confirm()) return;
    final err = await widget.st.restore(text);
    _msg(err == null ? _s.t('restoreDone') : _s.t(err));
  }

  Future<void> _importFile() async {
    final text = await Bell.importBackup();
    if (text == null) return;
    await _restore(text);
  }

  Future<void> _importPasted() async {
    final s = _s;
    final c = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.t('pasteText')),
        content: TextField(controller: c, maxLines: 8, decoration: InputDecoration(hintText: s.t('paste'), border: const OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('restoreBtn'))),
        ],
      ),
    );
    if (ok != true) return;
    await _restore(c.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    return Scaffold(
    bottomNavigationBar: const BelloraHomeBannerAd(placement: 'backup'),
      appBar: AppBar(title: Text(s.t('backup'))),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        Card(child: ListTile(leading: const Icon(Icons.save_alt), title: Text(s.t('exportFile')), onTap: _export)),
        Card(child: ListTile(leading: const Icon(Icons.copy), title: Text(s.t('copyText')), onTap: _copy)),
        Card(child: ListTile(leading: const Icon(Icons.folder_open), title: Text(s.t('importFile')), onTap: _importFile)),
        Card(child: ListTile(leading: const Icon(Icons.paste), title: Text(s.t('pasteText')), onTap: _importPasted)),
        Padding(padding: const EdgeInsets.all(12), child: Text(s.t('backupNote'), style: const TextStyle(fontSize: 13))),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(s.t('qrNote'), style: const TextStyle(fontSize: 12))),
      ]),
    );
  }
}
