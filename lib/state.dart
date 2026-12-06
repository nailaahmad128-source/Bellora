import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'bridge.dart';
import 'engine.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  AppData data = AppData();
  static const _key = 'bellora_data';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(_key);
    if (s != null) {
      try {
        data = AppData.fromJson(Map<String, dynamic>.from(jsonDecode(s) as Map));
        // Keep a copy of the very first v0.1 payload before it is rewritten in v0.2 format.
        if (!jsonDecode(s).containsKey('ver') && p.getString('bellora_data_v01_backup') == null) {
          await p.setString('bellora_data_v01_backup', s);
        }
      } catch (_) {
        await p.setString('bellora_data_corrupt_backup', s);
      }
    }
    if (data.onboarded) {
      // Persist migrated data without invoking Android during startup.
      await p.setString(_key, jsonEncode(data.toJson()));
    }
  }

  Future<void> initializeNative() async {
    if (!data.onboarded) return;
    await sync();
    await Bell.requestNotif();
  }

  Future<void> save({bool resync = true}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(data.toJson()));
    notifyListeners();
    if (resync) await sync();
  }

  Future<void> sync() => Bell.sync(engineRules(data));

  /// Restores the app to its first-launch state.
  /// Clears institution details, all timetables, holidays, overrides,
  /// sounds and preferences, then syncs an empty schedule to Android.
  Future<void> resetEverything() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    data = AppData();
    await save();
  }

  Map<String, dynamic> backupJson() {
    final j = data.toJson();
    return {
      'app': 'bellora',
      'backupVersion': 2,
      'created': DateTime.now().toIso8601String(),
      'data': j,
    };
  }

  /// Returns null on success or an error key.
  Future<String?> restore(String text) async {
    try {
      final m = Map<String, dynamic>.from(jsonDecode(text) as Map);
      if (m['app'] != 'bellora' || m['data'] == null) return 'badFile';
      final restored = AppData.fromJson(Map<String, dynamic>.from(m['data'] as Map));
      if (restored.profiles.isEmpty) return 'badFile';
      restored.onboarded = true;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('bellora_data_pre_restore', jsonEncode(data.toJson()));
      // Audio files are not part of a backup: keep this device's own custom sounds.
      restored.sound.paths = Map<String, String>.from(data.sound.paths);
      restored.sound.names = Map<String, String>.from(data.sound.names);
      data = restored;
      await save();
      return null;
    } catch (_) {
      return 'badFile';
    }
  }
}
