# Shebar Janala 1.0.1 (2)

Prepared on 29 November 2026 from commit `670a4fc`, with the version raised to `1.0.1+2`.

Package: `com.shebarjanala.shebar_janala_app`.

## Download from GitHub

Open [release v1.0.1](https://github.com/irfanAbir1231/nagorik-shathi-app-ui/releases/tag/v1.0.1) on any PC. Its assets include the signed APK, signed Play Store AAB, release notes, these instructions, SHA-256 checksums, and public upload certificate.

- [Download APK](https://github.com/irfanAbir1231/nagorik-shathi-app-ui/releases/download/v1.0.1/app-release.apk)
- [Download AAB](https://github.com/irfanAbir1231/nagorik-shathi-app-ui/releases/download/v1.0.1/app-release.aab)

The private signing key and passwords are only on the original PC and are excluded from GitHub. You can upload the already signed AAB from another PC without those files; future builds require a secure transfer of the signing files.

Copy `release-notes.txt` into the Play Console release notes field. It includes Bangla and English locale tags, with each translation below 500 characters.

## Signing

This is the first Play upload. A new RSA upload key was created locally:

- Private keystore: `android/app/upload-keystore.jks`
- Alias and passwords: `android/key.properties`
- Public certificate: `docs/play-store/upload-certificate-2026.pem` (also attached to the GitHub release)

The private keystore and properties file are ignored by Git. Back up both securely outside this checkout; they are needed to sign future uploads. Do not commit or publicly share either file.

Upload certificate SHA-1:

```
F7:BC:EA:12:67:5F:AD:58:26:0C:95:EC:3C:EE:74:6A:40:86:31:FF
```

Upload certificate SHA-256:

```
49:10:69:AB:10:F5:0F:BB:06:CD:E6:0A:1A:1B:BB:7D:DB:C4:FA:47:2D:AD:FA:11:76:3B:3B:67:A9:6C:AA:57
```

## Google sign-in

The build uses the existing web OAuth client ID recovered from the installed app:

```
898388662056-1655fih2qt1it103mia7b45d71bo1l6r.apps.googleusercontent.com
```

Register an Android OAuth client in the same Google Cloud project using this package name and the new upload certificate SHA-1 for direct APK installs. For installs distributed through Play, register the Play app-signing certificate SHA-1 shown in Play Console after enabling Play App Signing. Google sign-in requires those registrations; they cannot be completed from the local build alone.

## Build configuration

The project requires Dart 3.13.5 or newer. Flutter 3.47.7 was downloaded from the official archive and its ZIP checksum verified against the official release manifest. The SDK is local to `build/release-tools/flutter`; Flutter on the system PATH is older.

Gradle uses the `bin` distribution of the same pinned version, 9.3.1. The existing cached ZIP was verified against Gradle's official SHA-256 before use. Android NDK 28.2.13676358 was downloaded directly and verified against the Android repository checksum because the automatic installer stalled.

Use the production API default, `https://nagorik-shathi-app.vercel.app`, with email authentication enabled and the demo account picker and SMS flows disabled.

```powershell
$env:ANDROID_HOME = 'C:\Android\Sdk'
$env:ANDROID_SDK_ROOT = 'C:\Android\Sdk'
$env:JAVA_HOME = 'D:\app2\androidStudio\jbr'
& .\build\release-tools\flutter\bin\flutter.bat build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=898388662056-1655fih2qt1it103mia7b45d71bo1l6r.apps.googleusercontent.com
& .\build\release-tools\flutter\bin\flutter.bat build appbundle --release --dart-define=GOOGLE_SERVER_CLIENT_ID=898388662056-1655fih2qt1it103mia7b45d71bo1l6r.apps.googleusercontent.com
```

Successfully built outputs:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`

Before submission, finish the live-service checks and declarations in `listing.md`, including its source-website placeholders and reviewer access details.

## Validation

- `flutter test`: 74 tests passed; one live-backend suite skipped as configured.
- `flutter analyze --no-pub`: one existing informational style finding at `lib/app/router.dart:404` (`curly_braces_in_flow_control_structures`); no warnings or errors.
- Release APK and AAB builds passed. APK package metadata confirms version 1.0.1, version code 2, minimum SDK 24, and target SDK 36.
- APK signature verification passed; its signer matches the new upload key.
- APK ZIP alignment verification passed with `zipalign -c -P 16 -v 4`.
- AAB JAR signature verification passed; its signer matches the new upload key. The self-signed certificate warning is expected for an Android upload key.
- `git diff --check` passed.

SHA-256 checksums:

```
APK F3B2EFAFD79FB4CB8EAE1DD0B69BEB88367AE008B17E311F67EB93745BE42FC1
AAB 94FE215BF9572FB0929DC8832FB5BDE75AEAB60827FE973F38DCB07092136980
```

The existing phone installation uses a different certificate (SHA-256 `a6c126d73dfa693a1f32906f05e7b0791762916c95042aab90c2b818e3d593ab`). An in-place APK update was rejected with `INSTALL_FAILED_UPDATE_INCOMPATIBLE`; replacing that installation requires an uninstall and clears its local data.
