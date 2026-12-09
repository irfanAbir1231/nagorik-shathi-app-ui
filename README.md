# Nagorik Shathi — mobile app (Flutter)

Citizen app for the Shebar Janala backend (`/api/v1/*`, Next.js). See the backend repo's
`docs/technical/Flutter-Mobile-App-Implementation-Guideline.md` for the full plan.

## Run

1. Start the backend (`npm run dev`, seeded with `npm run setup`). It must include the
   bearer-token support (`X-Client: mobile`, `src/lib/http/mobile.ts`).
2. Android emulator:
   `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000`
   Physical phone: use your PC's LAN IP, e.g. `http://192.168.1.20:3000` (same Wi-Fi, allow port 3000
   in the firewall). Plain HTTP is for development only.
3. Demo login: `01712345678` / `1234`.

## Sign in with Google

New people register with "Continue with Google"; phone + PIN still signs in existing accounts.

1. In Google Cloud Console, set up the OAuth consent screen, then create two OAuth client IDs:
   - **Web application**: its ID is the value used below. No redirect URI is needed.
   - **Android**: package `com.shebarjanala.shebar_janala_app` plus the SHA-1 of the signing key.
     Add one for each key that signs the app: debug, upload, and Play App Signing.
2. Backend: set `GOOGLE_CLIENT_ID=<web client ID>`.
3. App: add `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID>` to `flutter run` / `flutter build`.

Without the app setting the Google button is hidden. If the account chooser closes by itself and no
error appears, check the Android client's package name and SHA-1.

SMS sign-up and code sign-in are hidden unless built with `--dart-define=OTP_FLOWS=true`.

## Sign in with email

New people can create an account with an email address and password. The backend keeps these in
Firebase Authentication (enable the Email/Password provider) and needs `FIREBASE_API_KEY`, the
project's Web API key. The app needs no Firebase setup. `--dart-define=EMAIL_AUTH=false` hides it.

## Release build

Signing reads `android/key.properties` (git-ignored), which points at the Play upload keystore:

```
storeFile=C:/path/to/upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Raise `version` in `pubspec.yaml` for every upload (the number after `+` must increase), then:

```
flutter build appbundle --release --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client ID>
```

The bundle is written to `build/app/outputs/bundle/release/app-release.aab`.

## Test

```
flutter analyze
flutter test                                   # unit + widget
flutter test --tags live --run-skipped \
  --dart-define=API_BASE_URL=http://localhost:3000   # against a real backend
```

After editing `lib/l10n/*.arb`: `flutter gen-l10n`.

## Layout

```
lib/core/       network (ApiClient, ApiResult), storage (TokenStore), i18n helpers
lib/features/   auth, home  (data / domain / application / presentation)
lib/l10n/       app_bn.arb, app_en.arb  (Bangla is the default)
```

Rules: widgets never call Dio; branch on the API error `code`, not its message; the refresh
token is exchanged once at a time (the server treats a replayed token as theft).
