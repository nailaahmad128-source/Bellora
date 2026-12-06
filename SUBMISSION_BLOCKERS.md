# Class Bell — before Google Play submission

This ZIP contains the renamed source project. It is **not yet a verified release build**. Do not upload it to production until every item below is resolved and tested.

1. **Publisher identity/contact:** replace the two placeholders in `PRIVACY_POLICY.md` and `privacy-policy.html` with the publisher's legal/registered name and a working support email.
2. **Public privacy URL:** publish the HTML policy at a public HTTPS URL accessible without login, then add that URL to Play Console and provide an in-app privacy-policy link. No public URL is included in this ZIP.
3. **AdMob production setup:** replace Google's sample App ID in `overlay/android/app/src/main/AndroidManifest.xml` with the real publisher App ID, and supply a real banner unit ID at build time. Current IDs are test/sample IDs, not monetization IDs.
4. **Consent:** implement and verify Google's UMP consent flow and a privacy-options entry point where required. The current source does not contain a verified consent flow.
5. **Signing:** create and securely back up the release keystore and add all four `BELLORA_*` GitHub Actions secrets. Without them, CI intentionally produces only a debug APK.
6. **Exact alarm policy:** `USE_EXACT_ALARM` is restricted on Google Play. Confirm eligibility for this app's core use case in Play Console; if not eligible, replace it with the supported special-access flow.
7. **Declarations:** complete Ads, Data safety, target audience/Families, content rating, app access and other Play Console declarations truthfully.
8. **Build and device testing:** run GitHub Actions successfully; install and test the signed AAB through internal testing on real Android devices, including alarm timing, reboot, battery restrictions, no internet, ad no-fill, backup/restore and consent.
9. **Store assets:** prepare screenshots, feature graphic, store description, support contact and release notes.

## Stable application ID

The Android application ID remains `com.mido.bellora` intentionally. The public display name is **Class Bell**. Keeping the existing ID avoids unnecessary changes to the native Kotlin package and build configuration.
