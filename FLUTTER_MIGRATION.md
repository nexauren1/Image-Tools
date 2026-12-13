# Flutter to Kotlin native migration

## Status

The native migration is being validated on the `develop` branch. The published `main` branch remains unchanged until the Kotlin APK builds, installs, preserves the production signing identity and passes an in-place update test.

## Why the build is changing

The published 1.22.0 app was built from `flutter_app/`. The repository also contains a substantial Kotlin/Jetpack Compose application in `app/`, including the native editor, image processors, account screens and Premium integration. The previous Android workflow still built Flutter, so the Kotlin application was not the release artifact.

The new Android Build workflow compiles `:app:assembleRelease` directly. It does not install Flutter or include `libflutter.so` in the native APK.

## Release identity — do not change

- Application ID: `com.nexauren.imagetools`
- Native migration candidate: **1.23.0**, version code **51**
- Minimum Android: 10 (API 29)
- Existing production signing certificate SHA-256:
  `0a710d4e508bc3eefa1d36863ebe943fe1f011331d006195d0123dd951b679ea`
- Reuse the existing GitHub Actions secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, and `KEY_PASSWORD`.

Never generate a replacement keystore or change the application ID for a normal store update. A successful CI build does not prove that an APK can update the currently installed store version; test the signed APK as an in-place update on a real device before publishing.

## Native application structure

- `app/src/main/java/com/nexauren/imagetools/MainActivity.kt`: Android entry point, Firebase state, theme and PayPal return handling.
- `app/src/main/java/com/nexauren/imagetools/ui/`: Compose navigation, home/library, tool workspace, batch, favorites, history, recipes, account, Premium and settings.
- `app/src/main/java/com/nexauren/imagetools/media/`: on-device image, export, PDF, OCR, face blur, GIF, EXIF and modern-format processing.
- `app/src/main/java/com/nexauren/imagetools/data/`: local preferences/history/recipes and Firebase entitlement repositories.
- `app/google-services.json`: existing Android Firebase configuration.

The native Image Compare tool was added during this migration. It compares two images with a draggable split and keeps both images on-device.

## Feature parity checklist

The native source contains implementations for the core editor, compression and conversion, crop/resize, filters/effects, watermarks, color operations, collage, batch processing, OCR, EXIF/metadata, face blur, PDF, GIF, social presets, HEIC/AVIF, split-grid and export operations.

The feature list must still be audited against the Flutter 1.22.0 baseline. Do not infer readiness from tool cards. In particular, validate:
- each tool's input, processing and export path;
- image quality, EXIF orientation, large images and memory use;
- batch processing and cancellation;
- Google/email authentication and account state;
- PayPal return deep-link and server-side Premium entitlement refresh;
- offline editing and recovery after returning to the app;
- app startup and in-place update on Android 10+.

Keep `flutter_app/` as a reference until these checks pass. It is not part of the native release build.

## Release gates

1. Run Cloudflare Worker tests and syntax validation.
2. Run native Android release unit tests and assemble the release APK.
3. Verify application ID, version name/code and absence of the Flutter runtime.
4. Sign with the existing production certificate and verify its SHA-256.
5. Verify APK alignment and install/launch on an Android emulator.
6. Test the signed APK as an in-place update on a real Android 10+ device.
7. Only then merge `develop` to `main` and publish the native APK.

The Gradle/AGP versions and Android API level are set in the root Gradle project and `app/build.gradle.kts`. The CI uses the Gradle 9.5 toolchain required by AGP 9.3 and installs the Android API 37.0 platform (compileSdkMinor = 0).
