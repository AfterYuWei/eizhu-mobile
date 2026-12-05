# Repository Guidelines

## Project Structure

Eizhu Mobile is a Flutter SSH client for iOS and Android. `lib/main.dart` starts the app. `lib/app/` wires Riverpod, routing, and session state. `lib/features/` holds feature screens and logic. `lib/core/` holds shared API, crypto, sync, storage, and UI code.

Flutter tests live in `test/`, with `test/fixtures/` and `test/support/`. `assets/` holds fonts and server icons. Platform runners live in `android/` and `ios/`. See `README.md` for integration checks.

## Cloud Sync Backend

Use the shared Eizhu Admin backend (`https://eizhu.yuweinfo.com/`) for account authentication and end-to-end encrypted cloud sync. Follow the `master-v1` and `/api/sync/v2` contracts in [API.md](API.md) and preserve compatibility with Eizhu Desktop. SSH sessions connect directly from the device to the target server.

## Phone and Tablet Layouts

Phones use bottom navigation and single-pane screens. At wide tablet widths, adapt Eizhu Desktop’s left server sidebar, main workspace, top terminal tabs, and neutral styling for touch. See `../XControl/DESIGN.md`. Use available width to adapt for portrait and split-screen.

## Build, Test, and Development

- `flutter pub get` installs dependencies. Use a Flutter SDK that satisfies the Dart constraint in `pubspec.yaml`.
- `flutter run` launches the app on a connected device, iOS simulator, or Android emulator.
- `flutter test` runs the Flutter suite. Pass a file path to run a focused test.
- `flutter analyze` checks Dart code with the repository’s `flutter_lints` configuration.
- `flutter build apk --debug` builds a debug Android APK. On macOS, `flutter build ios --debug --no-codesign` checks the unsigned iOS build.
- `dart run build_runner build` regenerates Drift code after changes to `lib/core/storage/database.dart`. Include the resulting `database.g.dart` in the change.

## Coding Style

Use two-space indentation and run `dart format` on changed Dart files. Use `snake_case.dart` filenames, `UpperCamelCase` types, and `lowerCamelCase` members. Reuse the theme and tokens in `lib/core/ui/` for shared styling.

## Testing

Use `flutter_test` and name test files `*_test.dart`. The repository has no configured coverage minimum. Add regression coverage for changed behavior and use `testWidgets` for UI interactions. Preserve the crypto and portable-format golden vectors that check desktop compatibility. Run `flutter test test/sync_engine_test.dart` after sync engine changes.

## Commits and Pull Requests

Follow the recent history with concise Chinese commit subjects that describe the change. In pull requests, summarize the behavior change, list the checks you ran, and link the relevant issue when available. Include screenshots for visible UI changes and note which device or simulator you used for manual checks.
