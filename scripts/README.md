# Localization tools

Run these tools from the repository root with its configured Flutter SDK.

## Native resources

`fvm dart run scripts/generate_native_localizations.dart` reads every complete ARB catalog and generates macOS menu
tables, Apple language declarations and Android's per-app language configuration. It preserves unrelated project
settings. Add `--check` to verify the checked-in output without writing files.

## Gallery artwork

`generate_gallery_previews.py` renders the actual example widgets using a dedicated disposable iOS simulator and native fonts.
It uses the original 402 × 874 artwork size, light/dark appearances and settled accessible animation states.
The capture entry lives in `capture_gallery_previews.dart`; it is developer tooling, separate from the shipped app.

Create and boot a disposable simulator, then create a temporary review folder and pass its new child output directory
and that simulator's identifier. The rendering target replaces the installed app, so do not use a personal test device.

```sh
mkdir /private/tmp/ui-templates-preview-review
python3 -B scripts/generate_gallery_previews.py \
  --device '<disposable iOS simulator identifier>' \
  --output /private/tmp/ui-templates-preview-review/rendered
```

Optional `--locales fr_FR,zh_Hant_HK` and `--appearances light` select a smaller review batch.
The default covers every catalog and both appearances. The receiver binds only to this Mac's loopback interface,
accepts the expected PNG names and dimensions, and saves a manifest and native test log beside the images.
The capture waits for image providers to finish decoding before reading pixels. Any rendering error, missing image,
timeout or incomplete process cleanup fails the run. The runner retains the app until the disposable simulator is removed.

Review the rendered text and layout, losslessly optimize the still PNGs with ImageOptim, and verify unchanged decoded
pixels, dimensions and transparency before updating shipped assets. Preserve the manifest and test evidence outside
temporary storage, then remove the completed temporary review folder and disposable simulator.

## Runtime lookup coverage

After adding or removing source messages, run `fvm dart run scripts/generate_localization_test.dart` to update the
generated runtime getter inventory. `fvm flutter test test/integration` checks real localization catalogs, bundled
gallery artwork and font licenses. `fvm flutter test test/localization_test.dart` checks locale selection and translated
interactions in the app. Run isolated logic with `fvm flutter test test/unit`.

## Codemagic workflow timeout

Every workflow uses Codemagic's native `max_build_duration: 30` for a 30-minute limit. Scripts run directly, and signing and built-in publishers keep their existing configuration.

Codemagic's YAML schema has no per-step or built-in store-upload timeout setting. The workflow limit does not establish a separate upload cutoff.

## Quick mobile screen tour

Run from the repository root on macOS, passing a new or empty output directory.

```sh
scripts/quick_tour.py iphone /private/tmp/ui-templates-iphone-pngs
```

Use `iphone`, `android-phone`, `ipad` or `android-tablet`. The runner uses FVM, cached Pub dependencies, Python 3 and FFmpeg. The iPhone and iPad use Xcode with iOS 27.2. Android runs use the local Android SDK, JDK 17 and the Android 36.1 Google Play ARM64 system image. Setup, builds and the new headless device are disposable. The output directory keeps the PNGs, driver log and `summary.json`, including failed screen names, crash reports and measured times. Help and Feedback use a test mail handler for opening, failure and the app's draft-ready confirmation. The share-sheet check stops before choosing a recipient.

The iPhone and iPad runners build a snapshot of the current commit so they can run alongside other devices in the same checkout. Their output also keeps the Flutter driver's `response.json` whenever the driver writes one.

Android tablet runs use a committed snapshot, one APK and a fresh headless Pixel Tablet. Run `scripts/quick_tour.py android-tablet <new-output-directory>` for the 68-state tour. Add `--resume-android-tablet <screen-names.json>` with a JSON array of missing state names to capture those states first with the same APK. The tablet driver writes and verifies that selection after Flutter installs the APK and before the Dart test starts.
