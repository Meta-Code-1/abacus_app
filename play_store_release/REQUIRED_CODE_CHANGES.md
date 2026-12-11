# Required Changes for APK / AAB Before Play Store Submission

This checklist lists every issue found in `d:\mobile\abacus_app\brain_builders_abacus` that **must** or **should** be addressed before submitting to Google Play.

---

## 1. Critical Blockers (Will Cause Rejection or Broken App)

### A. Missing `INTERNET` Permission in Release Builds
- **File:** `brain_builders_abacus/android/app/src/main/AndroidManifest.xml`
- **Current state:** Only `android.permission.POST_NOTIFICATIONS` is declared. `INTERNET` is only in `android/app/src/debug/AndroidManifest.xml`.
- **Impact:** A release `.apk` or `.aab` will fail to connect to `https://app2.brainbuilderchess.com/api` and WebSockets (`wss://`).
- **Fix:** Add `<uses-permission android:name="android.permission.INTERNET"/>` to `src/main/AndroidManifest.xml` (included in `play_store_release/templates/AndroidManifest.xml`).

### B. In-App APK Download & Self-Update Feature (Play Store Policy Violation)
- **Files:**
  - `brain_builders_abacus/lib/services/api_service.dart` (`downloadAndInstallApkInApp`, lines 42–120)
  - `brain_builders_abacus/lib/screens/home_screen.dart` (`Download APK` / `Download & Install APK` buttons, lines 867–887 and 1069–1089)
  - `brain_builders_abacus/lib/providers/realtime_sync_provider.dart` (lines 124–138, update notification text mentioning APK download)
- **Impact:** Google Play's **Device and Network Abuse** policy strictly forbids Play Store apps from downloading or installing APKs/executable binaries from outside Google Play. Keeping this code will get the app rejected or removed.
- **Fix:** Remove `downloadAndInstallApkInApp` and the APK download buttons in the Play Store build (or change the update button to open your app's Google Play Store URL via `launchUrl`).

### C. Missing In-App Account Deletion (Google Play User Data Policy)
- **Files:**
  - `brain_builders_abacus/lib/screens/signup_screen.dart` (supports creating accounts with name, email, phone, password, level)
  - `brain_builders_abacus/lib/screens/profile_screen.dart` (has Log Out, but no Delete Account option)
  - `brain_builders_abacus/backend/server.js` (currently only has admin-only `DELETE /api/admin/users/:id`)
- **Impact:** Because users can create an account inside the app, Google Play **requires** an in-app account deletion option AND an external web URL where users can request account/data deletion.
- **Fix:**
  1. Add an authenticated self-delete endpoint on the backend (e.g. `DELETE /api/auth/me` or `DELETE /api/users/me`) that deletes the user's account and associated personal data.
  2. Add a **Delete Account** button (with confirmation dialog) in `ProfileScreen` or `MyInformationScreen` / `Settings`.
  3. Host a public web page for account deletion requests and enter its URL in Play Console -> Data safety.

### D. Missing Signing Keystore & `android/key.properties`
- **File:** `brain_builders_abacus/android/app/build.gradle.kts` (lines 4–8, 35–51)
- **Current state:** `build.gradle.kts` already looks for `android/key.properties` for the `release` signing config, but neither `key.properties` nor a `.jks` keystore exists yet.
- **Fix:** Run `play_store_release/scripts/generate_keystore.ps1` to generate `upload-keystore.jks` and `android/key.properties`.

### E. Use `.aab` Instead of `.apk` for Play Store Upload
- **Impact:** Google Play Console rejects `.apk` files for new apps.
- **Fix:** Build an Android App Bundle using `flutter build appbundle --release` (done automatically by `play_store_release/scripts/build_play_store.ps1`). Use `.apk` only for local device testing.

---

## 2. High-Priority Improvements (Recommended Before Publishing)

### F. App Display Name (`android:label`)
- **File:** `brain_builders_abacus/android/app/src/main/AndroidManifest.xml` (line 5)
- **Current state:** `android:label="brain_builders_abacus"`
- **Fix:** Change to `android:label="Brain Builders Abacus"` (already updated in `templates/AndroidManifest.xml`).

### G. Verify `applicationId` & `targetSdk`
- **File:** `brain_builders_abacus/android/app/build.gradle.kts`
- **Current values:**
  - `applicationId = "com.brainbuilders.brain_builders_abacus"` — verify this is final before your first upload (cannot be changed later).
  - `compileSdk = flutter.compileSdkVersion`, `targetSdk = flutter.targetSdkVersion`, `minSdk = flutter.minSdkVersion`.
- **Check:** Confirm your installed Flutter SDK targets at least **Android 15 (API 35)** or **Android 16 (API 36)** so it meets Google Play's current `targetSdk` policy. If your Flutter SDK defaults lower, set `targetSdk = 35` (or `36`) explicitly in `defaultConfig`.

### H. Enable R8 Code Shrinking & Resource Shrinking (Optional, Recommended)
- **File:** `brain_builders_abacus/android/app/build.gradle.kts`
- In `buildTypes { release { ... } }`, you can enable:
  ```kotlin
  isMinifyEnabled = true
  isShrinkResources = true
  proguardFiles(
      getDefaultProguardFile("proguard-android-optimize.txt"),
      "proguard-rules.pro"
  )
  ```
  (A starter `proguard-rules.pro` is included in `play_store_release/templates/proguard-rules.pro`.)

### I. Settings Screen Placeholder
- **File:** `brain_builders_abacus/lib/screens/profile_screen.dart` (lines 226–237)
- Currently tapping **Settings** shows `"Settings feature coming soon!"`. Google Play reviewers sometimes flag unfinished placeholder features; either wire it up (e.g., Privacy Policy link, Delete Account, Notification settings) or hide the placeholder tile until ready.

---

## 3. Asset Size & Optimization

### J. Oversized & Duplicate Images in `assets/images/`
- **Observation:** Several PNGs are 2 MB–3.6 MB each, and multiple files are exact duplicates:
  - `4.png` and `abacus.png` (3,622,672 bytes each)
  - `28.png` and `41.png` (~3,482,371 bytes each)
  - `15.png` and `child.png` (2,969,361 bytes each)
  - `32.png` and `rubiks_cube.png` (2,156,421 bytes each)
  - `8.png` and `school_girl.png` (172,200 bytes each)
  - `6.png` and `trophy.png` (119,275 bytes each)
  - `7.png` and `graduation_cap.png` (52,308 bytes each)
- **Impact:** Large uncompressed PNGs inflate your `.aab`/`.apk` size and memory usage.
- **Recommendation:** Compress/resize oversized images to appropriate mobile resolutions (e.g. max 1024px) and remove unused duplicates after checking references in `lib/`.
