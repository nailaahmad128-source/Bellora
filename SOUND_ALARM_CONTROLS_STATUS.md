# Bellora 1.0.1 – Loud Bell, Vibration, Stop and One-Time Repeat

## Implemented in source
- New SoundCfg defaults: volume 100%, alarm-volume boost enabled, vibration enabled, repeat disabled.
- Vibration switch in Bell sounds settings.
- Optional repeat choice: off, repeat once after 1 minute, or repeat once after 2 minutes.
- Native Android bell service starts a repeating vibration pattern together with audio when enabled.
- Alarm volume boost raises Android alarm stream to maximum during playback and restores its previous level when playback ends or is stopped.
- Bell notification has a Stop action; tapping the notification itself also stops the active bell.
- Stop cancels playback/vibration and removes the active notification.
- If one-time repeat is selected, stopping schedules one further ring after the selected delay. It does not loop indefinitely.
- Added Android VIBRATE permission.
- Version bumped to 1.0.1+11.

## Important behavior
- Long imported audio is allowed to play fully by default, but the user can stop it immediately from the notification surface/action.
- Repeat is OFF by default. A selected repeat happens once after the user stops the first playback.
- Device silent/DND settings, OEM background restrictions, and hardware volume limits can still affect audibility.
- Volume boost temporarily changes the Android alarm stream to its maximum and restores the previous value after playback stops.

## Validation
- Source-level review completed.
- Flutter/Dart/Android build and device tests have not been run in this environment. Verify through GitHub Actions and test on a physical Android phone before release.
