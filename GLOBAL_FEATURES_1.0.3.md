# Bellora 1.0.3 – Smart Timetable Generator

## Added
- Smart timetable generator in the daily timetable editor.
- Configure first-period start time, number of periods (1–16), period length (5–240 minutes), optional break placement, and break length (0–180 minutes).
- Generated periods use the existing model and are saved through the existing state/Android synchronization path.
- Existing day schedules are protected by an explicit replace confirmation.
- Urdu and English translations for the new generator flow; other supported locales use the existing English fallback.

## Existing capabilities retained
Multiple profiles, weekly workdays, Ramadan/exam profiles, holidays, date overrides, sound controls, backup/restore, diagnostics, widget, and native alarm engine remain in place.

## Validation
Source-level changes only. Flutter/Dart/Gradle are not installed in the editing environment, so no compile, analyzer, automated test, APK build, or physical-device test is claimed. GitHub Actions must pass before release.
