# Teenti Mobile App

Flutter POS app. The Dart code is in `lib/`.

## Typography

All text styles come from the shared `TextTheme` in `lib/core/theme.dart`.

- No `fontSize` or `FontWeight` outside `lib/core/theme.dart`. Use a role: `Theme.of(context).textTheme.titleMedium`.
- Nothing below 12.
- One `displaySmall` per screen.
- `w700` only for headline and display numbers.
- Money and quantities use tabular figures: `textTheme.titleMedium?.tabular`.
