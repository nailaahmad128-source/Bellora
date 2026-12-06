# Class Bell Privacy Policy

**Effective date:** 6 December 2026  
**App:** Class Bell – Smart School and Madrasa Bell System  
**Developer / Publisher:** [ENTER YOUR LEGAL NAME OR REGISTERED BUSINESS NAME]  
**Privacy contact:** [ENTER A WORKING SUPPORT EMAIL ADDRESS]

This Privacy Policy explains how Class Bell handles information when you use the Class Bell mobile application. Please replace the publisher name and email above before publishing this policy. Do not publish it with placeholders.

## 1. Summary

Class Bell is an offline-first timetable and scheduled bell application for schools, madrasas, colleges, academies and other institutions.

- Timetables, institution names, profiles, holidays, overrides, sound preferences and related settings are stored locally on your device.
- Class Bell does not currently require you to create an account and does not operate a Class Bell user account or cloud-sync service.
- Class Bell does not send your timetable or institution profile to a Class Bell server.
- If you choose to export a backup, Class Bell writes a backup file to a location you select. If you choose to restore a backup, Class Bell reads the file you select.
- Class Bell displays a banner advertisement using Google Mobile Ads. Google’s advertising services may collect and process certain device and usage information as described below and in Google’s own policies.

## 2. Information stored on your device

To provide its features, Class Bell stores the following information locally on your device:

- Institution name and institution type that you enter.
- Timetable profiles, class/period names, times, working days, holidays and temporary schedule overrides.
- App preferences such as language, theme, sound volume, vibration and repeat settings.
- Names and app-private file paths for custom audio files that you select.
- App settings and limited local diagnostic/status information used by Class Bell’s bell and health-check features.

This information is used to operate your schedules, play the selected bell sounds, display your timetable and restore your settings. The current app source uses local device preferences and app-private storage for these purposes. Class Bell does not operate its own server to receive this information.

## 3. Files, audio and backups

When you select a custom audio file, Android’s document picker lets you choose the file. Class Bell copies the selected audio into its private app storage so it can play it at scheduled times. The current implementation limits an imported audio file to 25 MB and checks whether Android can read it.

Class Bell’s backup feature lets you export your timetable and settings as a JSON file to a location you choose, or import a backup file you select. The backup file is under your control after export. It may contain institution names, timetable information, preferences and schedule details. Custom audio files themselves are not included in the backup.

Do not share a backup file publicly if it contains information you consider private.

## 4. Advertising and third-party services

Class Bell uses the Google Mobile Ads SDK to request and display a banner ad on the Home screen. The app does not currently include interstitial, rewarded or app-open ads.

According to Google’s documentation for the Google Mobile Ads SDK, the SDK may automatically collect and share information such as:

- IP address, which may be used to estimate a device’s general location.
- Advertising or other device identifiers, such as the Android advertising ID and app set ID.
- Ad and app interactions, such as app launches, taps and ad views.
- Diagnostics and performance information, such as crash information, launch time, hang rate or energy usage.

Google may use this information for advertising, analytics, ad measurement, fraud prevention and service operation. Google states that SDK data is encrypted in transit using TLS. The exact information processed can depend on the SDK version, device settings, ad configuration, consent choices and applicable law.

Google’s privacy information:
- Google Privacy Policy: https://policies.google.com/privacy
- Google Play Mobile Ads data disclosure: https://developers.google.com/admob/android/privacy/play-data-disclosure

Class Bell does not receive the raw advertising identifiers or operate Google’s advertising systems. Google and its advertising partners process advertising information under their own terms and policies.

**Consent implementation notice for the publisher:** The current Class Bell source reviewed for this policy initializes Google Mobile Ads and displays a banner, but does not yet contain a verified Google User Messaging Platform (UMP) consent flow or an in-app privacy-options control. Before public release, the publisher must implement and test the required consent flow and update this policy if the final ad configuration or data practices differ. Do not claim that Class Bell currently provides a consent-management screen until it is implemented and tested.

## 5. Permissions and device functions

Depending on your Android version and the features you use, Class Bell may use these Android capabilities:

- Notifications: to show bell notifications and provide a stop control.
- Exact alarms / scheduled alarms: to trigger bells at the configured timetable times.
- Device restart notifications: to restore scheduled bells after the device restarts.
- Vibration: to vibrate when a bell rings if vibration is enabled.
- Wake lock / foreground media playback: to keep scheduled bell playback operating reliably.
- Internet and network state: used by the Google Mobile Ads SDK to request ads and check network availability.

The reviewed app source does not request camera, microphone, contacts or location permissions. Google Mobile Ads may infer approximate general location from an IP address as described in the Advertising section.

## 6. How information is shared

Class Bell does not sell your timetable, institution profile or custom sound information. Class Bell does not send this locally stored information to its own server.

Information handled by Google Mobile Ads may be shared with Google and its advertising partners for the purposes described in Google’s documentation and policies. Information may also be disclosed if required by applicable law or a valid legal process.

## 7. Data retention and deletion

Your timetable, institution profile, preferences and custom audio are retained in Class Bell’s local app storage until you delete them, reset the app, clear the app’s storage or uninstall Class Bell, subject to Android device behavior and backups you create.

You can:
- Use Class Bell’s reset function to clear Class Bell’s locally stored settings and schedules.
- Clear Class Bell’s storage or uninstall the app through Android settings to remove its app-private local data.
- Separately delete backup files you exported, using the file manager or storage location where you saved them.

Class Bell does not currently provide user accounts, so there is no Class Bell account to delete. Google may retain advertising-related information under Google’s own retention policies and user controls.

## 8. Children and institutional use

Class Bell is a timetable and bell utility for institutions. The publisher must accurately select the app’s target audience in Google Play Console. If the app is directed to children or includes children in its target audience, the publisher must ensure the app, advertising SDK configuration, ad content and disclosures comply with Google Play Families requirements and applicable child privacy laws. This policy does not by itself make an app compliant with those requirements.

## 9. Security

Class Bell stores timetable and preference data locally in the app’s private storage. Google states that information collected by the Google Mobile Ads SDK is encrypted in transit using TLS. No method of storage or transmission is completely secure, and users should protect their devices and exported backup files.

## 10. Changes to this policy

This policy may be updated when Class Bell’s features, advertising SDKs, data practices or legal requirements change. The latest version should be published at the privacy-policy URL shown in the app’s Google Play listing. The effective date at the top will be updated when material changes are made.

## 11. Contact

For privacy questions or requests, contact:

**Developer / Publisher:** [ENTER YOUR LEGAL NAME OR REGISTERED BUSINESS NAME]  
**Email:** [ENTER A WORKING SUPPORT EMAIL ADDRESS]

---

**Publisher publication checklist:** Replace both bracketed publisher fields; verify the final SDK and consent implementation; host this policy on a public HTTPS webpage that is accessible worldwide without login; add the same URL to Google Play Console and inside the app; and make the Play Console Data safety answers match the final released app and all included SDKs.
