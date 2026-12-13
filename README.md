# Nexauren Image Tools

Image Tools is a single Android image studio for editing, converting, compressing, preparing and inspecting images. The native migration is being developed on the `develop` branch; the published `main` release remains unchanged until the native build and update path are verified.

## Native Android migration

- Target version: **1.23.0** (version code **51**)
- Android application ID: `com.nexauren.imagetools`
- Native source: `app/` (Kotlin + Jetpack Compose)
- Minimum Android version: Android 10 (API 29)
- Target SDK: API 36; compile SDK: API 37.0 (target SDK remains 36)
- Image processing: on-device; user images are not uploaded for image operations
- Distribution: one universal APK, with no ABI-specific split downloads
- Accounts and Premium: existing Firebase Authentication, Firestore entitlement checks, Cloudflare Worker and PayPal integration

The Flutter project under `flutter_app/` is retained as a migration reference while feature parity is checked. The native Android workflow builds `:app:assembleRelease`; it does not compile or package the Flutter runtime.

## Image studio

Native tools currently include:

- **Core editing:** crop, resize, smart resize, fit canvas, rotate, mirror, brightness, contrast, saturation, warmth, exposure, tint and automatic enhancement.
- **Compression and formats:** compression, target file size, JPEG/PNG/WebP conversion, HEIC/AVIF export and metadata cleaning.
- **Creative effects:** filters, negative, blur, sharpen, pixelate, border, rounded corners, vignette, posterize, duotone, film grain, color pop, outline and glitch.
- **Design utilities:** text watermark, logo watermark, color replacement, social presets, collage and image splitting.
- **Privacy and documents:** image details, EXIF information, face blur, OCR, image-to-PDF, PDF merge, document scan and Base64.
- **New in the native migration:** **Image Compare**, with two local images and an adjustable before/after reveal slider.

Other native screens include batch processing, history, favorites, saved recipes, account, Premium and settings. A catalogue entry is not by itself proof that an operation is ready for release; each processing path must pass the migration checks.

## Local processing and privacy

Image editing and export run on the device. Source images are selected through Android's system photo picker. The app uses Firebase for account and entitlement state; the PayPal client secret stays on the Cloudflare Worker and is never embedded in the APK.

Public legal and support pages are served by the Cloudflare Worker:

- Home: `https://steep-pine-34fe.nexaurenstore.workers.dev/`
- Privacy: `https://steep-pine-34fe.nexaurenstore.workers.dev/privacy`
- Terms: `https://steep-pine-34fe.nexaurenstore.workers.dev/terms`
- Support and account deletion: `https://steep-pine-34fe.nexaurenstore.workers.dev/support`

## Build and validation

The **Android Build** GitHub Actions workflow now uses the native Gradle project:

```bash
gradle --no-daemon :app:testReleaseUnitTest :app:assembleRelease
```

The workflow runs Cloudflare Worker tests, builds the Kotlin/Compose release APK, verifies the package/version metadata, signs with the existing production certificate when release secrets are available, and installs the signed APK on an Android emulator.

Required GitHub Actions secrets for signed release builds:

- `KEYSTORE_BASE64`
- `KEYSTORE_PASSWORD`
- `KEY_ALIAS`
- `KEY_PASSWORD`

The expected production certificate SHA-256 is:

```
0a710d4e508bc3eefa1d36863ebe943fe1f011331d006195d0123dd951b679ea
```

Do not upload the native APK as an app-store update until CI passes and an in-place update has been tested on a real Android 10+ device. The package name and signing certificate must remain unchanged for an update over the currently published application.

## Migration status

The native code and release workflow are under validation on `develop`. The Flutter implementation is retained for comparison until feature parity, account/Premium behavior, large-image handling, offline use and the existing store update path have all been verified. See [FLUTTER_MIGRATION.md](FLUTTER_MIGRATION.md) for the migration checklist.
