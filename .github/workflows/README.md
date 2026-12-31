# My Chat — MVP v0.2

Flutter cross-platform starter for Android and iOS.

## Included in this increment
- Email/password registration and sign-in
- Phone number OTP sign-in flow using Firebase Auth
- Basic user profile creation
- Display-name user search
- Deterministic direct-chat ID and chat creation
- Firestore-backed chat list and real-time text messages
- Starter Firestore Security Rules

## Required Firebase setup
1. Create a Firebase project.
2. Add Android and iOS apps to the project.
3. Enable Email/Password and Phone providers in Firebase Authentication.
4. Create a Cloud Firestore database.
5. Install Flutter and platform toolchains.
6. Run:
   ```bash
   flutter pub get
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
7. Uncomment the `firebase_options.dart` import in `lib/main.dart` and pass
   `DefaultFirebaseOptions.currentPlatform` to `Firebase.initializeApp`.
8. Publish `firestore.rules` to Firestore Rules after reviewing and testing them.
9. Configure Android SHA fingerprints and iOS phone-auth requirements as requested by Firebase.
10. Run `flutter run`.

## Phone OTP notes
Phone authentication requires Firebase phone provider activation, app verification
(Play Integrity/reCAPTCHA as applicable), valid phone formatting with country code,
and regional SMS availability. Test with Firebase test phone numbers first to avoid
unnecessary SMS charges and rate limits.

## Important limitations
This is an MVP development scaffold, not a production-ready messaging service.
- Search currently uses a case-sensitive displayName prefix query.
- The starter rules allow signed-in users to read basic user profiles for discovery;
  before public launch, minimize exposed profile fields and add abuse controls.
- Client-side direct-chat creation and mirrored chat indexes need emulator testing.
- No media upload, push-notification delivery, read receipts, presence, group chat,
  admin dashboard, or end-to-end encryption yet.
- The sample rules are a starting point and must be tested with Firebase Emulator
  Suite before production use.
- Do not store sensitive information in public user profile documents.
