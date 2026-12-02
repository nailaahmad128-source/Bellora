import 'dart:convert';
import 'package:flutter/services.dart';

dynamic _deep(dynamic v) {
  if (v is Map) return v.map((k, x) => MapEntry(k.toString(), _deep(x)));
  if (v is List) return v.map(_deep).toList();
  return v;
}

class Bell {
  static const _c = MethodChannel('bellora/engine');

  static Future<void> sync(Map<String, dynamic> rules) async {
    try {
      await _c.invokeMethod('syncRules', jsonEncode(rules));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> health() async {
    try {
      final r = await _c.invokeMethod('health');
      return Map<String, dynamic>.from(_deep(r) as Map);
    } catch (_) {
      return {'error': true};
    }
  }

  static Future<Map<String, dynamic>> score() async {
    try {
      final r = await _c.invokeMethod('score');
      return Map<String, dynamic>.from(jsonDecode(r as String) as Map);
    } catch (_) {
      return {'error': true};
    }
  }

  static Future<void> ring(String slot, String title, String body) async {
    try {
      await _c.invokeMethod('ring', {'slot': slot, 'title': title, 'body': body});
    } catch (_) {}
  }

  static Future<void> requestNotif() async {
    try {
      await _c.invokeMethod('requestNotif');
    } catch (_) {}
  }

  static Future<void> openSetting(String type) async {
    try {
      await _c.invokeMethod('openSetting', type);
    } catch (_) {}
  }

  /// Returns {path, name} of the copied file in permanent app storage,
  /// {error: message} if the file could not be imported, or null if cancelled.
  static Future<Map<String, String>?> pickSound(String slot) async {
    try {
      final r = await _c.invokeMethod('pickSound', slot);
      if (r == null) return null;
      final m = Map<String, dynamic>.from(r as Map);
      return {'path': m['path'] as String, 'name': m['name'] as String};
    } on PlatformException catch (e) {
      return {'error': e.message ?? 'error'};
    } catch (_) {
      return {'error': 'error'};
    }
  }

  static Future<void> clearSound(String slot) async {
    try {
      await _c.invokeMethod('clearSound', slot);
    } catch (_) {}
  }

  static Future<void> preview(String slot, String path, int volume) async {
    try {
      await _c.invokeMethod('previewSound', {'slot': slot, 'path': path, 'volume': volume});
    } catch (_) {}
  }

  static Future<void> stopPreview() async {
    try {
      await _c.invokeMethod('stopPreview');
    } catch (_) {}
  }

  static Future<bool> exportBackup(String name, String json) async {
    try {
      final r = await _c.invokeMethod('exportBackup', {'name': name, 'json': json});
      return r == true;
    } catch (_) {
      return false;
    }
  }

  static Future<String?> importBackup() async {
    try {
      final r = await _c.invokeMethod('importBackup');
      return r as String?;
    } catch (_) {
      return null;
    }
  }
}
