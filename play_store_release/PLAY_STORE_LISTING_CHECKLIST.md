# Google Play Console Listing & Compliance Checklist

Use this checklist when filling out your app details in [Google Play Console](https://play.google.com/console).

---

## 1. Store Listing Graphic Assets (Required)

Prepare these assets before submitting:
- [ ] **App Icon:** `512 x 512 px`, 32-bit PNG (no alpha if possible or clean icon), max 1024 KB. *(You can export a clean 512x512 version of `brain_builders_abacus/assets/images/logo.png`.)*
- [ ] **Feature Graphic:** `1024 x 500 px`, PNG or JPEG (no transparency), max 15 MB.
- [ ] **Phone Screenshots:** At least **2 screenshots** (recommended 4–8), 16:9 or 9:16 aspect ratio, min dimension 320 px, max 3840 px (PNG or JPEG). Capture key screens: Home, Abacus Practice, Quizzes/Exams, Chess, Profile.
- [ ] **7-inch & 10-inch Tablet Screenshots (optional/recommended):** If supporting tablets.

## 2. Store Listing Copy

- **App Name (max 30 chars):** `Brain Builders Abacus`
- **Short Description (max 80 chars):** e.g. `Learn abacus mental math, practice quizzes, exams, and chess interactively.`
- **Full Description (max 4000 chars):** Describe abacus practice, level-based courses, quizzes & exams, leaderboard, and interactive chess module.
- **App Category:** `Education`
- **Contact Details:** Support email address (and optional website/phone).

## 3. Data Safety Form Guide (Mapped to Actual App Code)

Based on the current codebase (`signup_screen.dart`, `my_information_screen.dart`, `api_service.dart`):

- **Does your app collect or share any of the required user data types?** -> **Yes**
- **Is all user data collected by your app encrypted in transit?** -> **Yes** (uses `https://app2.brainbuilderchess.com/api` and `wss://`)
- **Do you provide a way for users to request that their data is deleted?** -> **Yes** (must implement in-app + web deletion URL before submission!)

Data types collected in the current code:
1. **Personal info:**
   - **Name** (`fullName` in signup/profile) — App functionality, Account management
   - **Email address** (`email` in signup/profile) — App functionality, Account management
   - **Phone number** (`phone` in signup/profile) — App functionality, Account management
2. **Photos and videos:**
   - **Photos** (optional profile photo via `image_picker` in `my_information_screen.dart`) — App functionality, Account management
3. **App activity / Educational records (if applicable):**
   - Quiz/exam scores and student level stored on backend (`api_service.dart`) — App functionality

*(Update these answers if you add analytics, crash reporting, or ads in the future.)*

## 4. Target Audience & Families Policy (Important!)

Because this is an Abacus & Chess educational app with child-oriented visuals:
- Decide your **Target Age Group** carefully in Play Console (`App content -> Target audience and content`).
- **If you select age groups under 13 (or under 18 in some regions):**
  - Your app must comply with Google Play's **Families Policy**.
  - Avoid collecting unnecessary personal data from children, ensure your Privacy Policy clearly addresses children's data / parental consent, and ensure no non-Families-compliant ad/tracking SDKs are included.
- **If the app is intended for students managed by parents/teachers or ages 13+:**
  - Make sure store listing text, screenshots, and target age selection align consistently so Google reviewers don't flag a "Target audience mismatch."

## 5. App Access for Google Play Reviewers

Since the app requires login (`LoginScreen` / `SignupScreen`):
- Under **App content -> App access**, select **"All or some functionality in my app is restricted"**.
- Provide a working **test student account** (email + password) and clear instructions so the Google Play reviewer can sign in and test all screens.

## 6. Closed Testing Requirement (New Personal Accounts)

- For **personal** Play Console accounts created after November 2023, Google requires running a **Closed test with at least 12 testers opted-in for 14 consecutive days** before you can apply for Production access.
- Organization accounts (with D-U-N-S verification) do not have the 12-tester 14-day requirement.
