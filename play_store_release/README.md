# Google Play Store Publishing Guide — Brain Builders Abacus

This folder contains all templates, scripts, checklists, and instructions needed to prepare and publish **Brain Builders Abacus** (`com.brainbuilders.brain_builders_abacus`) to the Google Play Store.

> **Important:** Google Play Console **requires an `.aab` (Android App Bundle)** for all new app submissions—not a `.apk`. You can still build a `.apk` for local testing on your phone, and both commands are supported by `scripts/build_play_store.ps1`.

---

## Folder Contents

- [REQUIRED_CODE_CHANGES.md](./REQUIRED_CODE_CHANGES.md) — Critical code, manifest, and policy fixes required in `brain_builders_abacus` before Play Store submission.
- [PLAY_STORE_LISTING_CHECKLIST.md](./PLAY_STORE_LISTING_CHECKLIST.md) — Store graphics, Data Safety form answers, Account Deletion requirements, and Content Rating / Families guidance.
- [PRIVACY_POLICY_TEMPLATE.md](./PRIVACY_POLICY_TEMPLATE.md) — Privacy Policy & Account Deletion page template tailored to this app's data usage.
- [templates/AndroidManifest.xml](./templates/AndroidManifest.xml) — Fixed Android manifest adding `INTERNET` permission and display label `Brain Builders Abacus`.
- [templates/key.properties.template](./templates/key.properties.template) — Template for `brain_builders_abacus/android/key.properties`.
- [templates/proguard-rules.pro](./templates/proguard-rules.pro) — R8/ProGuard rules if code shrinking is enabled.
- [templates/android_release.yml](./templates/android_release.yml) — Optional GitHub Actions workflow for building signed `.aab` / `.apk` in CI.
- [scripts/generate_keystore.ps1](./scripts/generate_keystore.ps1) — PowerShell helper to create your upload keystore (`.jks`) and `key.properties`.
- [scripts/build_play_store.ps1](./scripts/build_play_store.ps1) — PowerShell helper to run pre-flight checks and build the signed `.aab` (and optional `.apk`).

---

## Step-by-Step Publishing Process

### Step 1: Fix Required App & Manifest Issues
Read [REQUIRED_CODE_CHANGES.md](./REQUIRED_CODE_CHANGES.md) carefully and apply the fixes in `brain_builders_abacus/` **before** building:
1. **Add `INTERNET` permission & proper `android:label`** in `brain_builders_abacus/android/app/src/main/AndroidManifest.xml` (a ready-to-copy file is in `templates/AndroidManifest.xml`).
2. **Remove / disable in-app APK downloading & installation** (`downloadAndInstallApkInApp` in `lib/services/api_service.dart` and the "Download APK" buttons in `lib/screens/home_screen.dart`). Google Play rejects apps that self-update or install APKs outside the Play Store.
3. **Add an in-app Account Deletion flow** (and a hosted web deletion URL) since users can sign up in-app.
4. **Optimize oversized/duplicate assets** in `assets/images/` (optional but strongly recommended to cut download size).

### Step 2: Install Build Prerequisites (Local Machine)
On this machine, Android SDK was found at `C:\Users\ayush\AppData\Local\Android\Sdk` (with API 35, 36, 37.0 platforms), while `flutter` and `keytool` (JDK) were not on `PATH`.
- Install **Flutter SDK** (stable) and add `<flutter>\bin` to your Windows `PATH`: https://docs.flutter.dev/get-started/install/windows
- Ensure **JDK 17** (`keytool`) is available (either via Android Studio's bundled JBR or Eclipse Temurin JDK 17).
- Verify in a new terminal:
  ```powershell
  flutter doctor -v
  keytool -help
  ```
- *(Alternative)* If you prefer not to build locally, copy `templates/android_release.yml` to `.github/workflows/android_release.yml` and configure your keystore as GitHub Secrets.

### Step 3: Generate Your Release Upload Keystore
Run the helper script from PowerShell:
```powershell
cd d:\mobile\abacus_app\play_store_release\scripts
.\generate_keystore.ps1
```
This creates:
- `brain_builders_abacus/android/app/upload-keystore.jks`
- `brain_builders_abacus/android/key.properties`

> **CRITICAL:** Back up `upload-keystore.jks` and your passwords in a password manager / secure offline backup. Never commit `.jks` or `key.properties` to Git (they are already listed in `android/.gitignore`).

### Step 4: Set App Version & Verify Application ID
1. Open `brain_builders_abacus/android/app/build.gradle.kts` and confirm `applicationId = "com.brainbuilders.brain_builders_abacus"` is the exact final package name you want on Google Play (**cannot be changed after publishing**).
2. In `brain_builders_abacus/pubspec.yaml`, verify:
   ```yaml
   version: 1.0.0+1
   ```
   Every new upload to Google Play must increment the build number (`+1` -> `+2`, `+3`, ...).

### Step 5: Build the Signed Release App Bundle (`.aab`) and Test `.apk`
Run:
```powershell
cd d:\mobile\abacus_app\play_store_release\scripts
.\build_play_store.ps1 -BuildApk
```
This will:
- Verify `android/key.properties` and `INTERNET` permission exist
- Build `brain_builders_abacus/build/app/outputs/bundle/release/app-release.aab` (for Google Play)
- Build `brain_builders_abacus/build/app/outputs/apk/release/app-release.apk` (for testing on an Android phone)
- Copy both artifacts into `play_store_release/output/`

Install `app-release.apk` on a real Android device and test:
- Login / Sign up against `https://app2.brainbuilderchess.com/api`
- Profile image upload (`image_picker`)
- Quizzes, exams, chess, and notifications
- Account deletion flow

### Step 6: Prepare Policy & Store Listing Assets
Follow [PLAY_STORE_LISTING_CHECKLIST.md](./PLAY_STORE_LISTING_CHECKLIST.md) and host [PRIVACY_POLICY_TEMPLATE.md](./PRIVACY_POLICY_TEMPLATE.md) on a public HTTPS URL (e.g., on `brainbuilderchess.com` or GitHub Pages).

### Step 7: Upload & Publish in Google Play Console
1. Sign up / log in to [Google Play Console](https://play.google.com/console) (\$25 one-time registration fee).
2. Click **Create app** -> Name: `Brain Builders Abacus`, Default language, App, Free.
3. Complete all items under **App content** (Privacy Policy URL, App access credentials for Google reviewers, Ads declaration, Content rating, Target audience, Data safety, Government/Financial/Health declarations).
4. Complete **Main store listing** (icon, feature graphic, phone/tablet screenshots, short & full description).
5. Go to **Testing -> Closed testing** (if using a personal Play Console account created after Nov 2023, Google requires **at least 12 testers opted-in continuously for 14 days** before unlocking Production).
   - Enable **Play App Signing** when prompted and upload `app-release.aab`.
6. Once testing is approved, go to **Production -> Create new release**, promote or upload `app-release.aab`, and submit for review.
