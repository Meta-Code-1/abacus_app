# Google OAuth Setup Guide — Brain Builders Abacus

Google Sign-In (`google_sign_in` v7) is integrated into the Flutter app and `POST /api/auth/google` on the backend. Follow these steps in **Google Cloud Console** and **Google Play Console** to activate it.

---

## 1. Fill Out the "Create OAuth client ID" Form (Android)

On the **Android** OAuth client ID screen in Google Cloud Console:

- **Application type:** `Android`
- **Name:** `abacus` (or `Brain Builders Abacus Android`)
- **Package name:** `com.brainbuilders.brain_builders_abacus`
- **SHA-1 certificate fingerprint (Upload / Local Release Keystore):**
  ```text
  28:14:5F:00:B6:6C:15:D8:D7:E7:AD:31:36:73:2D:8F:0D:1F:DA:27
  ```

### Important: Add Play App Signing SHA-1 After Uploading to Play Console
When you upload `app-release.aab` to Google Play Console with **Play App Signing** enabled, Google re-signs your app for Play Store users with a separate **App signing key**.
1. In **Google Play Console -> Test and release -> Setup -> App signing**, copy the **App signing key certificate SHA-1**.
2. In **Google Cloud Console -> APIs & Services -> Credentials**, create a **second Android OAuth client ID** with:
   - Package name: `com.brainbuilders.brain_builders_abacus`
   - SHA-1: `<your Play App Signing SHA-1>`
*(If you also test debug builds locally, generate `~/.android/debug.keystore` and create a third Android OAuth client ID with its debug SHA-1.)*

---

## 2. Create a "Web application" OAuth Client ID (Required for Backend Verification)

`google_sign_in` on Android needs a **Web application** Client ID (`serverClientId`) in the **same Google Cloud project** so it can issue a verifiable ID token for your backend:
1. In **Google Cloud Console -> APIs & Services -> Credentials -> + Create credentials -> OAuth client ID**.
2. Choose **Application type:** `Web application`.
3. Name it `Brain Builders Backend` and click **Create** (no redirect URI needed for mobile ID-token flow).
4. Copy the generated **Client ID** (looks like `1234567890-xxxxxxxx.apps.googleusercontent.com`).

---

## 3. Configure Your Backend (`backend/.env`)

On your server (`https://app2.brainbuilderchess.com`), add these variables to `backend/.env`:
```env
GOOGLE_CLIENT_ID=1234567890-xxxxxxxx.apps.googleusercontent.com
GOOGLE_AUTO_APPROVE=false
```
- `GOOGLE_AUTO_APPROVE=false` keeps new Google sign-ups in `pending` admin approval status (matching email sign-up). Set to `true` if you want new Google users approved immediately.
- Then run `npm install` in `backend/` and restart the Node.js server.

---

## 4. Build the App With Your Web Client ID

Pass your Web Client ID when running `build_play_store.ps1`:
```powershell
cd D:\mobile\abacus_app\play_store_release\scripts
.\build_play_store.ps1 -BuildApk -GoogleWebClientId "1234567890-xxxxxxxx.apps.googleusercontent.com"
```
*(Or set `defaultValue` of `googleServerClientId` in `brain_builders_abacus/lib/services/api_service.dart`.)*

---

## 5. OAuth Consent Screen Checklist

In **Google Cloud Console -> Google Auth platform (or OAuth consent screen)**:
- Add scopes: `email`, `profile`, `openid`
- Add **Authorized domain:** `brainbuilderchess.com`
- Privacy Policy link: `https://app2.brainbuilderchess.com/privacy-policy`
- Switch Publishing status from **Testing** to **In production** before releasing to Play Store users (otherwise only listed test Google accounts can sign in).
