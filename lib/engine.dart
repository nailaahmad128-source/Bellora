import 'l10n.dart';
import 'models.dart';

/// Builds the rules document the native Kotlin engine stores and renews alarms from.
Map<String, dynamic> engineRules(AppData d) {
  final s = S(d.languageCode);
  return {
    'enabled': d.enabled,
    'languageCode': d.languageCode,
    'inst': d.inst,
    'warnMin': d.sound.warnMin,
    'str': {
      'started': s.t('started'),
      'ended': s.t('ended'),
      'breakStarted': s.t('breakStarted'),
      'breakEnded': s.t('breakEnded'),
      'warnText': s.n('warnText', d.sound.warnMin),
    },
    'profiles': d.profiles.map((p) => p.toJson()).toList(),
    'holidays': d.holidays.map((h) => h.toJson()).toList(),
    'overrides': d.overrides.map((o) => o.toJson()).toList(),
    'sounds': {for (final k in kSlots) k: d.sound.paths[k] ?? ''},
    'volume': d.sound.volume,
    'maxSec': d.sound.maxSec,
    'boost': d.sound.boost,
    'vibration': d.sound.vibration,
    'repeatMin': d.sound.repeatMin,
  };
}

bool holidayOn(AppData d, DateTime date) {
  final ds = dateStr(date);
  return d.holidays.any((h) => ds.compareTo(h.from) >= 0 && ds.compareTo(h.to) <= 0);
}

DayOverride? overrideOn(AppData d, DateTime date) {
  final ds = dateStr(date);
  for (final o in d.overrides) {
    if (o.date == ds) return o;
  }
  return null;
}

/// Mirrors android PlanBuilder.periodsFor (holiday > override > ranged profile > regular/shift profiles).
List<Period> periodsForDate(AppData d, DateTime date) {
  final ds = dateStr(date);
  final wd = date.weekday;
  if (holidayOn(d, date)) return [];
  final o = overrideOn(d, date);
  if (o != null) {
    if (o.off) return [];
    if (o.periods != null) return (o.periods!.toList()..sort((a, b) => a.startMin.compareTo(b.startMin)));
  }
  final ranged = d.profiles.where((p) => p.enabled && p.ranged && p.from != null && p.to != null && ds.compareTo(p.from!) >= 0 && ds.compareTo(p.to!) <= 0).toList();
  final List<Profile> chosen;
  if (ranged.isNotEmpty) {
    ranged.sort((a, b) => b.priority.compareTo(a.priority));
    chosen = [ranged.first];
  } else {
    chosen = d.profiles.where((p) => p.enabled && !p.ranged).toList();
  }
  final out = <Period>[];
  for (final p in chosen) {
    if (p.workDays.contains(wd)) out.addAll(p.days[wd] ?? <Period>[]);
  }
  out.sort((a, b) => a.startMin.compareTo(b.startMin));
  return out;
}
