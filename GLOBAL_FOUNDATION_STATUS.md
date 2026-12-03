# Bellora 1.0 Global Foundation – Work Log

## Included in this iteration
- Added persistent `languageCode` to AppData while retaining migration from the previous `ur` boolean.
- Added a 15-language language registry and language picker in onboarding and Settings.
- Added core translated labels for the common app navigation and timetable actions.
- Added localized weekday labels for the 15 selected languages.
- Configured Flutter MaterialApp locale and supportedLocales from the language registry.
- Passed the selected language code to the native rules payload.
- Updated Android home-screen widget countdown labels for the supported language codes (with English fallback).
- Bumped app version to 1.0.0+10.

## Important translation status
This is the localization foundation, not a finished professional translation of every screen. At this stage, common core labels have translations for the listed languages; strings not yet translated use English fallback (Urdu remains fully served by the existing Urdu/English table). Each language still needs full screen-by-screen translation review, native speaker proofreading, and layout testing.

## Validation status
- Source files and ZIP structure reviewed.
- Flutter/Dart SDK is not installed in this execution environment, so `flutter analyze`, Dart tests, Android build, and device tests were not run.
- Do not publish this iteration as a production release until GitHub Actions passes and real-device tests are completed.
