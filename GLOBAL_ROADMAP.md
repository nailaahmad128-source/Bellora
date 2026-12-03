# Bellora – Global Product Roadmap

Bellora's product promise: a free, offline-first and dependable automatic bell/timetable
system for schools, madrasas, colleges, academies and Quran institutes worldwide.
Revenue model: advertising, without interrupting bell operation or essential workflows.

## P0 – Reliability before growth
- Exact-alarm permission education, health diagnostics and graceful fallback.
- Alarm rescheduling after boot, time/timezone changes, app updates and permission changes.
- Reliable foreground playback, notification Stop, vibration and volume behavior.
- Test matrix for Android versions and major OEM battery restrictions.
- Preserve ledger truth: playback started is not proof that sound was audible.

## P1 – Timetable product quality
- Multiple institutions/profiles, classes, rooms and shifts.
- Weekly schedules, holidays, exam/Ramadan schedules and date overrides.
- Reusable institution templates and timetable duplication.
- Clear conflict detection and preview before saving.
- Backup/restore with versioned schema and migration tests.

## P2 – International usability
- Complete screen-by-screen translation and native-speaker proofreading.
- RTL validation for Urdu and Arabic; date/time/number formatting by locale.
- Light/dark themes, scalable text, accessible contrast and large touch targets.
- Low-memory/low-end device performance and offline-first operation.

## P3 – Responsible advertising
- Integrate Google Mobile Ads only after obtaining the AdMob app ID and ad unit IDs.
- Start with one adaptive banner on a non-critical screen and a clearly labelled native ad
  in a natural content break; collapse empty ad containers when no ad is returned.
- Do not show ads during ringing, Stop, alarm notifications, timetable editing/saving,
  backup/restore or other critical actions.
- App-open/interstitial formats are deferred until retention and user experience are proven.
- Use test ad units during development; never click live ads while testing.
- Add required privacy policy, consent management where applicable, Data Safety disclosures,
  child-directed/family policy review where relevant, and ad request/error/revenue monitoring.

## P4 – Launch and continuous improvement
- Store listing localization, screenshots, demo video, support contact and privacy page.
- Internal testing with a small group of institutions before public rollout.
- Measure crash-free sessions, retained active users, alarm ledger outcomes, ad fill/eCPM
  and feedback; do not optimize revenue at the expense of bell reliability.

## Product rules
1. Core timetable and bell features remain free.
2. Bell delivery and Stop controls must never depend on an ad request.
3. No forced ad on app exit, on ringing, or immediately after a critical action.
4. No claim of guaranteed ringing: Android/OEM restrictions and device state can affect delivery.
5. Release only after CI and real-device acceptance tests pass.
