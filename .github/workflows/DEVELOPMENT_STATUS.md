# My Chat development status

## Completed in source scaffold
- Flutter app shell and navigation
- Email/password authentication
- Firebase Phone OTP verification flow
- User profile bootstrap
- Display-name search
- Direct chat creation
- Firestore message stream and text send
- Initial Firestore rules

## Next engineering tasks
1. Validate dependency compatibility with the selected Flutter stable version.
2. Run `flutter analyze` and widget/unit tests.
3. Add Firebase Emulator Suite tests for every Firestore rule.
4. Replace broad user-profile read access with privacy-preserving discovery.
5. Add server-side chat-index synchronization using trusted Cloud Functions.
6. Add push notifications and FCM token lifecycle.
7. Add image/file uploads with Storage Rules and file validation.
8. Add rate limiting, block/report workflows, admin moderation and audit logs.
9. Design and threat-model end-to-end encryption before claiming E2EE support.
10. Build signed Android release and iOS archive after project credentials are configured.
