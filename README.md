# Bellora 1.0.2
Set Your Timetable Once. Let Bellora Handle Every Bell.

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
    git add -A && git commit -m "Bellora v0.2" && git push origin main
GitHub > Actions > "Build Bellora" > latest run > Artifacts: `bellora-apk-N`, `bellora-aab-N`.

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
* A delayed repeat is skipped if Bellora has since been disabled.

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
* AdMob is **not yet integrated**; app ID, ad unit IDs, consent/privacy work and test ads are still required.
