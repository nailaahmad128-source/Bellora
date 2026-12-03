const kPalette = [0xFF0B6B3A, 0xFF1976D2, 0xFF7B1FA2, 0xFFD81B60, 0xFF00897B, 0xFF5D4037];
const kBreakColor = 0xFFF59E0B;
const kSlots = ['start', 'end', 'brk', 'warn'];

String fmt(int m) => '${(m ~/ 60 % 24).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

String dateStr(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDate(String s) {
  final p = s.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
}

class Period {
  String id;
  String name;
  int startMin;
  int endMin;
  String kind; // period | break
  int color;
  bool warn;

  Period({required this.id, required this.name, required this.startMin, required this.endMin, this.kind = 'period', this.color = 0xFF0B6B3A, this.warn = true});

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 's': startMin, 'e': endMin, 'k': kind, 'c': color, 'w': warn};

  factory Period.fromJson(Map<String, dynamic> j) => Period(
        id: (j['id'] ?? '') as String,
        name: (j['name'] ?? '') as String,
        startMin: (j['s'] ?? 0) as int,
        endMin: (j['e'] ?? 0) as int,
        kind: (j['k'] ?? 'period') as String,
        color: (j['c'] ?? 0xFF0B6B3A) as int,
        warn: (j['w'] ?? true) as bool,
      );

  Period clone() => Period.fromJson(toJson());
}

List<Period> clonePeriods(List<Period> l) => l.map((p) => p.clone()).toList();

Map<int, List<Period>> _daysFromJson(dynamic raw) {
  final d = <int, List<Period>>{};
  if (raw is Map) {
    raw.forEach((k, v) {
      d[int.parse(k.toString())] = (v as List).map((e) => Period.fromJson(Map<String, dynamic>.from(e as Map))).toList();
    });
  }
  return d;
}

class Profile {
  String id;
  String name;
  String kind; // regular | shift | ramadan | exam
  bool enabled;
  String? from;
  String? to;
  int priority;
  List<int> workDays;
  Map<int, List<Period>> days;

  Profile({required this.id, required this.name, this.kind = 'regular', this.enabled = true, this.from, this.to, int? priority, List<int>? workDays, Map<int, List<Period>>? days})
      : priority = priority ?? (kind == 'exam' ? 20 : (kind == 'ramadan' ? 10 : 0)),
        workDays = workDays ?? [1, 2, 3, 4, 5, 6],
        days = days ?? {};

  bool get ranged => kind == 'ramadan' || kind == 'exam';

  List<Period> forDay(int wd) => (days[wd] ?? <Period>[]).toList()..sort((a, b) => a.startMin.compareTo(b.startMin));

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind,
        'enabled': enabled,
        'from': from ?? '',
        'to': to ?? '',
        'priority': priority,
        'workDays': workDays,
        'days': days.map((k, v) => MapEntry(k.toString(), v.map((p) => p.toJson()).toList())),
      };

  factory Profile.fromJson(Map<String, dynamic> j) {
    final f = (j['from'] ?? '') as String;
    final t = (j['to'] ?? '') as String;
    return Profile(
      id: (j['id'] ?? '') as String,
      name: (j['name'] ?? '') as String,
      kind: (j['kind'] ?? 'regular') as String,
      enabled: (j['enabled'] ?? true) as bool,
      from: f.isEmpty ? null : f,
      to: t.isEmpty ? null : t,
      priority: j['priority'] as int?,
      workDays: List<int>.from((j['workDays'] ?? [1, 2, 3, 4, 5, 6]) as List),
      days: _daysFromJson(j['days']),
    );
  }

  Profile copy(String newId, String newName, String newKind) => Profile(
        id: newId,
        name: newName,
        kind: newKind,
        workDays: List<int>.from(workDays),
        days: days.map((k, v) => MapEntry(k, clonePeriods(v))),
      );
}

class DateRange {
  String id;
  String from;
  String to;
  String title;
  DateRange({required this.id, required this.from, required this.to, this.title = ''});
  Map<String, dynamic> toJson() => {'id': id, 'from': from, 'to': to, 'title': title};
  factory DateRange.fromJson(Map<String, dynamic> j) =>
      DateRange(id: (j['id'] ?? '') as String, from: (j['from'] ?? '') as String, to: (j['to'] ?? '') as String, title: (j['title'] ?? '') as String);
}

class DayOverride {
  String date;
  bool off;
  List<Period>? periods;
  String title;
  DayOverride({required this.date, this.off = false, this.periods, this.title = ''});
  Map<String, dynamic> toJson() => {
        'date': date,
        'off': off,
        'title': title,
        if (periods != null) 'periods': periods!.map((p) => p.toJson()).toList(),
      };
  factory DayOverride.fromJson(Map<String, dynamic> j) => DayOverride(
        date: (j['date'] ?? '') as String,
        off: (j['off'] ?? false) as bool,
        title: (j['title'] ?? '') as String,
        periods: j['periods'] == null ? null : (j['periods'] as List).map((e) => Period.fromJson(Map<String, dynamic>.from(e as Map))).toList(),
      );
}

class SoundCfg {
  Map<String, String> paths;
  Map<String, String> names;
  int volume;
  int maxSec; // 0 = play the whole file
  bool boost;
  bool vibration;
  int repeatMin;
  int warnMin;
  SoundCfg({Map<String, String>? paths, Map<String, String>? names, this.volume = 100, this.maxSec = 0, this.boost = true, this.vibration = true, this.repeatMin = 0, this.warnMin = 2})
      : paths = paths ?? {},
        names = names ?? {};
  Map<String, dynamic> toJson() => {'paths': paths, 'names': names, 'volume': volume, 'maxSec': maxSec, 'boost': boost, 'vibration': vibration, 'repeatMin': repeatMin, 'warnMin': warnMin};
  factory SoundCfg.fromJson(Map<String, dynamic> j) => SoundCfg(
        paths: Map<String, String>.from((j['paths'] ?? {}) as Map),
        names: Map<String, String>.from((j['names'] ?? {}) as Map),
        volume: (j['volume'] ?? 100) as int,
        maxSec: (j['maxSec'] ?? 0) as int,
        boost: (j['boost'] ?? true) as bool,
        vibration: (j['vibration'] ?? true) as bool,
        repeatMin: (j['repeatMin'] ?? 0) as int,
        warnMin: (j['warnMin'] ?? 2) as int,
      );
}

class AppData {
  String inst;
  String type;
  String languageCode;
  bool get ur => languageCode == 'ur';
  set ur(bool value) => languageCode = value ? 'ur' : 'en';
  int theme; // 0 system, 1 light, 2 dark
  bool enabled;
  bool onboarded;
  List<Profile> profiles;
  List<DateRange> holidays;
  List<DayOverride> overrides;
  SoundCfg sound;

  AppData({this.inst = '', this.type = 'school', this.languageCode = 'ur', this.theme = 0, this.enabled = true, this.onboarded = false, List<Profile>? profiles, List<DateRange>? holidays, List<DayOverride>? overrides, SoundCfg? sound})
      : profiles = profiles ?? [],
        holidays = holidays ?? [],
        overrides = overrides ?? [],
        sound = sound ?? SoundCfg();

  Profile? get mainProfile {
    for (final p in profiles) {
      if (p.kind == 'regular') return p;
    }
    return profiles.isEmpty ? null : profiles.first;
  }

  Map<String, dynamic> toJson() => {
        'ver': 2,
        'inst': inst,
        'type': type,
        'ur': ur,
        'languageCode': languageCode,
        'theme': theme,
        'enabled': enabled,
        'onboarded': onboarded,
        'profiles': profiles.map((p) => p.toJson()).toList(),
        'holidays': holidays.map((h) => h.toJson()).toList(),
        'overrides': overrides.map((o) => o.toJson()).toList(),
        'sound': sound.toJson(),
      };

  /// Reads both the v0.1 format (single timetable: wd + days) and the v0.2 format.
  /// v0.1 data is migrated into one "regular" profile so no timetable is lost.
  factory AppData.fromJson(Map<String, dynamic> j) {
    final d = AppData(
      inst: (j['inst'] ?? '') as String,
      type: (j['type'] ?? 'school') as String,
      languageCode: (j['languageCode'] as String?) ?? (((j['ur'] ?? true) as bool) ? 'ur' : 'en'),
      theme: (j['theme'] ?? 0) as int,
      enabled: (j['enabled'] ?? j['en'] ?? true) as bool,
      onboarded: (j['onboarded'] ?? j['ob'] ?? false) as bool,
    );
    if (j['profiles'] != null) {
      d.profiles = (j['profiles'] as List).map((e) => Profile.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      d.holidays = ((j['holidays'] ?? []) as List).map((e) => DateRange.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      d.overrides = ((j['overrides'] ?? []) as List).map((e) => DayOverride.fromJson(Map<String, dynamic>.from(e as Map))).toList();
      if (j['sound'] != null) d.sound = SoundCfg.fromJson(Map<String, dynamic>.from(j['sound'] as Map));
    } else if (j['days'] != null) {
      d.profiles = [
        Profile(
          id: 'main',
          name: 'Regular',
          workDays: List<int>.from((j['wd'] ?? [1, 2, 3, 4, 5, 6]) as List),
          days: _daysFromJson(j['days']),
        )
      ];
    }
    return d;
  }
}

List<Period> generatePeriods({required int start, required int count, required int len, required int breakAfter, required int breakLen, required String periodWord, required String breakWord}) {
  final l = <Period>[];
  var t = start;
  final stamp = DateTime.now().microsecondsSinceEpoch;
  for (var i = 1; i <= count; i++) {
    l.add(Period(id: 'p${stamp}_$i', name: '$periodWord $i', startMin: t, endMin: t + len, color: kPalette[(i - 1) % kPalette.length]));
    t += len;
    if (i == breakAfter && i < count && breakLen > 0) {
      l.add(Period(id: 'b${stamp}_$i', name: breakWord, startMin: t, endMin: t + breakLen, kind: 'break', color: kBreakColor, warn: false));
      t += breakLen;
    }
  }
  return l;
}
