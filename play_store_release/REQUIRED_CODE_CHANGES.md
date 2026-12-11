# Required Changes for APK / AAB Before Play Store Submission

This checklist lists every issue found in `d:\mobile\abacus_app\brain_builders_abacus` that **must** or **should** be addressed before submitting to Google Play.

---

## 1. Critical Blockers (Will Cause Rejection or Broken App)

### A. Missing `INTERNET` Permission in Release Builds — **[FIXED]**
- **File:** `brain_builders_abacus/android/app/src/main/AndroidManifest.xml`
- Added `<uses-permission android:name="android.permission.INTERNET"/>`.

### B. In-App APK Download & Self-Update Feature — **[FIXED]**
- Removed `downloadAndInstallApkInApp` and `uploadApkFile` from `lib/services/api_service.dart`.
- Removed `Download APK` / `Download & Install APK` buttons from `lib/screens/home_screen.dart` and APK download wording from `lib/providers/realtime_sync_provider.dart`.

### C. Missing In-App Account Deletion & Public Deletion URL — **[FIXED]**
- Added `DELETE /api/auth/account`, `POST /api/auth/public-delete-account`, and `GET /account-deletion` (plus `GET /privacy-policy`) in `backend/server.js` and `backend/public/`.
- Added `deleteOwnAccount()` in `lib/services/api_service.dart`, `deleteAccount()` in `lib/providers/auth_provider.dart`, and **Delete Account** + **Settings & Privacy** links in `lib/screens/profile_screen.dart`.
- **Action needed:** Deploy the updated `backend/` to `app2.brainbuilderchess.com` so `https://app2.brainbuilderchess.com/account-deletion` and `/privacy-policy` are live before Play Console submission.

### D. Signing Keystore & `android/key.properties` — **[FIXED]**
- Generated `brain_builders_abacus/android/app/upload-keystore.jks` and `brain_builders_abacus/android/key.properties`. Back both up securely!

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
