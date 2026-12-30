# Teenti Mobile App

Flutter POS app. The Dart code is in `lib/`.

## Typography

All text styles come from the shared `TextTheme` in `lib/core/theme.dart`.

- No `fontSize` or `FontWeight` outside `lib/core/theme.dart`. Use a role: `Theme.of(context).textTheme.titleMedium`.
- Nothing below 12.
- One `displaySmall` per screen.
- `w700` only for headline and display numbers.
- Screen titles are 24 (`headlineSmall`). The app bar has this from the theme: don't set a style for the title.
- Fields and buttons are 14 (`bodyMedium`, `labelLarge`). Give each `TextField` `style: textTheme.bodyMedium`. Only the main sale buttons ("Complete sale", "Confirm payment") use `titleMedium`.
- List rows are 14 with 12 for the details. `ListTile` has this from the theme: don't set a style for the title.
- Money and quantities use tabular figures: `textTheme.titleMedium?.tabular`.

Exempt from these rules:

- `lib/core/receipt_printer.dart`: its font is for the printed PDF receipt.
- The "Teenti" logo text in `lib/screens/splash_screen.dart`.

## Running tests

A `flutter test` run once used about 16 GB of memory and crashed the computer.

- Run tests with `flutter test --concurrency=1`.
- Never run two Flutter commands at once, or in the background.
- Before each run, check that no earlier `flutter test` is still running: `pgrep -af "flutter_tester|frontend_server"`. (Android Studio's own `flutter_tools ... daemon` is fine.)
- If a run is killed or hangs, stop and tell the user. Don't retry.
