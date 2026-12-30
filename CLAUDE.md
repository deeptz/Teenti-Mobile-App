# Teenti Mobile App

Flutter POS app. The Dart code is in `lib/`.

## Typography

All text styles come from the shared `TextTheme` in `lib/core/theme.dart`.

- No `fontSize` or `FontWeight` outside `lib/core/theme.dart`. Use a role: `Theme.of(context).textTheme.titleMedium`.
- Nothing below 12.
- One `displaySmall` per screen.
- `w700` only for headline and display numbers.
- Fields and buttons are 14 (`bodyMedium`, `labelLarge`). Give each `TextField` `style: textTheme.bodyMedium`. Only the main sale buttons ("Complete sale", "Confirm payment") use `titleMedium`.
- Money and quantities use tabular figures: `textTheme.titleMedium?.tabular`.

Exempt from these rules:

- `lib/core/receipt_printer.dart`: its font is for the printed PDF receipt.
- The "Teenti" logo text in `lib/screens/splash_screen.dart`.
