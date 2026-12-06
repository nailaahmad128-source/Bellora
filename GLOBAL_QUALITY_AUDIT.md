# Bellora 1.0.3 – Global Quality Audit

## Source inspected
- Base archive: Bellora 1.0.1 (version 1.0.1+11)
- Flutter UI, data models, localization, timetable engine, Kotlin AlarmManager engine,
  receivers, foreground playback service, diagnostics, widget, tests and GitHub Actions workflow.

## What is already present
- Offline-first timetable rules and native Kotlin alarm scheduling.
- Rolling 14-day alarm window, daily renewal, boot/time/timezone/app-update rescheduling.
- Alarm ledger distinguishes receiver delivery, playback start, fallback notification,
  failures, late events and missed events.
- Multiple timetable profiles, holidays, date overrides, Ramadan/exam profile priority.
- Custom sound import, vibration, volume boost, Stop notification action and optional one-time repeat.
- Health diagnostics, backup/restore, widget, Bell Score and 15-language localization foundation.
- CI workflow runs Flutter analysis, Dart tests, Kotlin unit tests and builds APK/AAB.

## Changes made in this iteration
- A newly triggered timetable bell now cancels a still-pending one-time repeat, avoiding an
  unexpected extra ring overlapping a later scheduled bell.
- The one-time repeat uses `setExactAndAllowWhileIdle` when exact-alarm access is available;
  otherwise it falls back to `setAndAllowWhileIdle` (Android may delay it).
- A pending repeat checks that Bellora still has enabled rules before ringing.
- Version bumped to 1.0.2+12.

## Important gaps – do not describe these as completed
- **AdMob is not integrated in this source.** There is no Google Mobile Ads dependency,
  app ID, banner/native/app-open unit configuration, consent flow or ad event measurement.
  Real AdMob integration needs the publisher's app ID and ad unit IDs, and a testing phase
  with Google's test ad units before production IDs are enabled.
- Localization is a foundation, not full professional translation of every screen.
- No automated physical-device test currently proves that every OEM will deliver a bell
  on time, play audibly, or show the Stop action on the lock screen.
- No automated release signing secrets are included in the source archive.
- QR-based timetable sharing is not implemented; current backup uses file/text transfer.

## Android exact-alarm and Play policy note
Bellora's central function is time-sensitive institution bell scheduling. Android requires
checking exact-alarm access and handling denial/revocation. The current source includes an
exact-alarm health check and a settings shortcut. Before publishing, verify the selected
permission against the current Google Play policy and the app's declared core use case.
Do not assume `USE_EXACT_ALARM` is automatically acceptable: Google Play restricts it to
qualifying core alarm/timer/calendar use cases. If the app does not qualify, use the
user-granted `SCHEDULE_EXACT_ALARM` route and clearly explain the permission.

## Required release gates
1. GitHub Actions must pass Dart analysis, Dart tests, Kotlin tests, APK and AAB builds.
2. Install the release APK on at least two Android versions and test exact-alarm permission
   granted/denied, notifications denied, reboot, time/timezone changes, battery saver,
   DND, imported long audio, Stop, vibration and one-time repeat.
3. Verify no repeat occurs after disabling the bell system or after a later scheduled bell
   supersedes the pending repeat.
4. Add and test AdMob only after app ID/ad unit IDs and privacy/consent requirements are ready.

## Validation in this workspace
- ZIP structure and source files inspected.
- XML/manifest and source-level checks can be performed here.
- Flutter, Dart, Gradle and Kotlin compiler are not installed in this workspace; no compile,
  unit-test execution or physical-device test is claimed.


## 1.0.3 feature iteration
- Added the Smart Timetable Generator and protected replacement flow.
- Added duplication of regular/shift profiles as a new editable shift profile.
- Updated version to 1.0.3+13.
- New feature labels have Urdu and English translations; full translation of every screen in all 15 locales remains outstanding.
- No Flutter/Dart/Gradle compiler is available in this environment; compilation and device validation remain mandatory in GitHub Actions and on real devices.


## 1.0.4 ad and release-preparation changes
- Added `google_mobile_ads` and startup initialization.
- Added one bottom anchored adaptive banner on Home only; no app-open/interstitial/rewarded ads.
- Uses Google sample test App ID and test banner IDs by default. Publisher must replace the App ID and pass a production banner ID with `--dart-define`.
- Added INTERNET and ACCESS_NETWORK_STATE permissions.
- Added a CI guard so version-tag builds fail if release-signing secrets are absent.
- Added Play Store checklist and privacy-policy template.
- Consent/UMP, publisher IDs, final privacy policy URL, target audience declarations, signed release and real-device tests remain publisher/release gates.


## First Play release reset and build safeguards
- Version is reset to `1.0.0+1` because the app has not yet been publicly released.
- CI now uses the pubspec version instead of replacing the Android version code with the GitHub run number.
- Without all four release-signing secrets, CI creates only a debug APK; it does not create a Play-submittable release AAB.
- With all four secrets, CI creates signed release APK and AAB.
- Android Gradle patch explicitly targets API 36 for new Play submissions in December 2026.
- Play release still requires publisher-specific AdMob IDs, UMP consent setup, a real privacy policy and contact, Play Console declarations, signing key custody, and successful real-device/internal testing.
