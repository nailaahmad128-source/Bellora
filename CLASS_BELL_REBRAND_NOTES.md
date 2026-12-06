# Class Bell — rebrand notes

- Public app name: **Class Bell**.
- Android launcher label and Flutter app title now show Class Bell.
- Notification/channel labels, in-app brand strings, privacy policy and release checklist updated.
- Android application ID remains `com.mido.bellora` to preserve the existing native package/signing continuity. This ID is not the public app name shown to users.
- Internal Dart package name, Kotlin package/class names, SharedPreferences keys, resource identifiers and GitHub signing secret names remain unchanged intentionally; changing them is unnecessary for a display-name rebrand and could break persisted data or build wiring.
