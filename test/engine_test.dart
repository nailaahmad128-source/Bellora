import 'package:flutter_test/flutter_test.dart';
import 'package:bellora/engine.dart';
import 'package:bellora/models.dart';

Period _p(String n, int s, int e) => Period(id: n, name: n, startMin: s, endMin: e);

void main() {
  // 2026-03-02 is a Monday.
  final monday = DateTime(2026, 3, 2);

  test('v0.1 data migrates into one regular profile without losing periods', () {
    final old = {
      'inst': 'School',
      'type': 'school',
      'ur': true,
      'en': true,
      'ob': true,
      'wd': [1, 2, 3],
      'days': {
        '1': [
          {'id': 'a', 'name': 'P1', 's': 480, 'e': 520, 'k': 'period', 'c': 4279331642, 'w': true}
        ]
      },
    };
    final d = AppData.fromJson(old);
    expect(d.onboarded, true);
    expect(d.profiles.length, 1);
    expect(d.profiles.first.workDays, [1, 2, 3]);
    expect(d.profiles.first.days[1]!.first.name, 'P1');
  });

  test('v0.2 JSON round trip keeps everything', () {
    final d = AppData(inst: 'X', onboarded: true, profiles: [
      Profile(id: 'm', name: 'Main', days: {1: [_p('A', 480, 520)]}),
      Profile(id: 'r', name: 'Ram', kind: 'ramadan', from: '2026-03-01', to: '2026-03-30', days: {1: [_p('B', 540, 580)]}),
    ], holidays: [DateRange(id: 'h', from: '2026-03-10', to: '2026-03-12', title: 'Break')], overrides: [DayOverride(date: '2026-03-05', off: true)]);
    final back = AppData.fromJson(d.toJson());
    expect(back.profiles.length, 2);
    expect(back.profiles[1].from, '2026-03-01');
    expect(back.holidays.first.title, 'Break');
    expect(back.overrides.first.off, true);
  });

  test('holiday silences the day', () {
    final d = AppData(profiles: [Profile(id: 'm', name: 'M', days: {1: [_p('A', 480, 520)]})], holidays: [DateRange(id: 'h', from: '2026-03-02', to: '2026-03-02')]);
    expect(periodsForDate(d, monday), isEmpty);
  });

  test('exam beats ramadan beats regular', () {
    final d = AppData(profiles: [
      Profile(id: 'm', name: 'M', days: {1: [_p('R', 480, 520)]}),
      Profile(id: 'r', name: 'Ram', kind: 'ramadan', from: '2026-03-01', to: '2026-03-30', days: {1: [_p('M', 540, 580)]}),
      Profile(id: 'e', name: 'Exam', kind: 'exam', from: '2026-03-02', to: '2026-03-02', days: {1: [_p('E', 600, 640)]}),
    ]);
    expect(periodsForDate(d, monday).single.name, 'E');
  });

  test('temporary override replaces timetable; off override silences', () {
    final base = Profile(id: 'm', name: 'M', days: {1: [_p('R', 480, 520)]});
    final d = AppData(profiles: [base], overrides: [DayOverride(date: '2026-03-02', periods: [_p('X', 700, 740)])]);
    expect(periodsForDate(d, monday).single.name, 'X');
    d.overrides = [DayOverride(date: '2026-03-02', off: true)];
    expect(periodsForDate(d, monday), isEmpty);
  });

  test('non working weekday gives no periods', () {
    final d = AppData(profiles: [Profile(id: 'm', name: 'M', workDays: [1], days: {2: [_p('R', 480, 520)]})]);
    expect(periodsForDate(d, DateTime(2026, 3, 3)), isEmpty);
  });
}
