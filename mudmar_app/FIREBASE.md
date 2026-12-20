# Customer push notifications

For a fresh checkout, download both client configurations for `com.mudmar.app` from the [Mudmar Firebase project](https://console.firebase.google.com/project/mudmar-67a80/settings/general). The files are ignored by Git.

- iOS requires `ios/Runner/GoogleService-Info.plist` in the Runner resource bundle.
- Android uses `android/app/google-services.json` when present.

For signed iOS builds, select the Apple team that owns the bundle ID and enable Push Notifications on the App ID. Configure APNs in Firebase Cloud Messaging for sandbox and production. Keep APNs private keys out of the app and repository.

Apply the Laravel FCM migration before testing. Sign in on a device, grant notification permission, and check that the authenticated PUT to `/api/v1/me/fcm-token` returns 204. Verify a test notification on that device. Signing out should delete only that session’s registration.
