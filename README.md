# Class Bell 1.0.0
Set Your Timetable Once. Let Class Bell Handle Every Bell.

Offline-first automatic bell for schools, madrasas, colleges and academies.
Flutter UI + native Kotlin alarm engine. No local Flutter build is needed: GitHub Actions builds APK and AAB.

## How automatic renewal works (no need to reopen the app)
* Flutter only pushes the *rules* (profiles, holidays, temporary days, sounds) to Kotlin.
* Kotlin (`PlanBuilder`) computes bells itself and registers the next 14 days (max 200) with `AlarmManager`.
* The window renews itself after every bell, every night at 03:00, at boot / unlock, on time or timezone change,
  after an app update and when the exact-alarm permission changes. Long holidays cannot run it dry.
* Any timetable change in the app cancels and rebuilds the registered alarms. Duplicate and stale alarms are ignored. Disabling the bell system also cancels the daily renewal alarm.
* Every bell writes an honest ledger (`recv` / `play` / `fail` / `late` / `missed`). Receiver delivery is not counted as successful playback; only a successful MediaPlayer start is counted as playback started. Simultaneous events are coalesced into one physical ring while retaining all event labels.

## Build (Termux + GitHub Actions)
    cd ~/bellora
    git rm -r -q --cached build .dart_tool android pubspec.lock 2>/dev/null   # drop old generated files from Git
    git add -A && git commit -m "Class Bell v1.0.0" && git push origin main
GitHub > Actions > "Build Class Bell" > latest run > Artifacts: `bellora-apk-N`, `bellora-aab-N`.

## Release signing (GitHub Secrets)
1. Termux: `pkg install openjdk-17`, then
   `keytool -genkeypair -v -keystore bellora.jks -alias bellora -keyalg RSA -keysize 2048 -validity 10000`
2. `base64 -w0 bellora.jks` and copy the output.
3. Repo > Settings > Secrets and variables > Actions > New repository secret:
   `BELLORA_KEYSTORE_BASE64`, `BELLORA_STORE_PASSWORD`, `BELLORA_KEY_ALIAS` (bellora), `BELLORA_KEY_PASSWORD`.
4. Keep `bellora.jks` and its passwords backed up OUTSIDE Git. Never commit them (`.gitignore` blocks `*.jks`).
Without the secrets the workflow still builds, but signs with the debug key and prints a warning.

## Known limits
* Force Stop deletes every alarm Android holds for the app; bells resume only after the app is opened again.
* A powered-off phone cannot ring; the schedule is restored at boot, missed bells are not replayed.
* Audibility cannot be verified: the app records that playback started, not that sound left the speaker.
* QR sharing is not implemented; backup works by file or copied text.
* Dart analysis, Dart tests and Kotlin unit tests are required CI gates; any failure stops the build.

## Current release notes (1.0.2)
* A new scheduled bell cancels any pending one-time repeat to prevent overlapping rings.
* One-time repeat uses an exact alarm when Android grants exact-alarm access, with an inexact fallback otherwise.
* A delayed repeat is skipped if Class Bell has since been disabled.

## v0.3 historical fixes
* Foreground notification is removed when playback ends.
* Disabled schedules cancel both bell alarms and the renewal alarm.
* Simultaneous period transitions retain both start/end events in one ring.
* Receiver delivery is reported separately from confirmed MediaPlayer start.
* Overlapping periods are rejected by the timetable editor.
* Dart analysis and Dart/Kotlin tests are mandatory CI gates.

Builds have not been executed in this environment. The first GitHub Actions run remains the authoritative compile/test check, followed by real-device alarm testing.


## Product readiness
* See `GLOBAL_QUALITY_AUDIT.md` for the source audit, known gaps and release gates.
* See `GLOBAL_ROADMAP.md` for the global product and responsible advertising roadmap.
* Google Mobile Ads SDK is integrated with a Home banner, but the manifest still uses Google’s sample App ID and the banner uses Google’s test unit by default. Production IDs and a verified UMP consent flow are still required.


## Current release notes (1.0.3)
* Added a Smart Timetable Generator for a selected weekday: first start time, 1–16 periods, period length, optional break placement and break length.
* Existing day schedule is protected by a confirmation before replacement.
* Added duplication of regular/shift timetable profiles as a new editable shift profile.
* New generator and duplication labels are translated in Urdu and English; other locales use the app's English fallback for these new labels.


## 1.0.4 – Play Store preparation and careful ads
* Added Google Mobile Ads SDK initialization.
* Added one anchored adaptive banner on the Home dashboard only. It is kept away from bell controls, timetable editing, notifications, lock screen and widgets.
* Banner defaults to Google's official test unit IDs and collapses after load failure; production requires the publisher's own AdMob App ID and Banner Ad Unit ID.
* Added Play Store release checklist and privacy-policy template.
* Version-tag CI runs now require release-signing secrets.
* This is a preparation build, not a production-ready release. See `PLAY_STORE_RELEASE_CHECKLIST.md`.


## First public release preparation
- Version reset to `1.0.0+1` because no prior public Play Store release has been made.
- CI only creates a debug APK without release-signing secrets. Signed release APK/AAB require all four signing secrets.
- Read `PLAY_STORE_RELEASE_CHECKLIST.md` before publishing. AdMob publisher IDs, UMP consent configuration, publisher contact details, final privacy policy, Play Console declarations, signing key and real-device testing are not included and must be supplied/verified.
