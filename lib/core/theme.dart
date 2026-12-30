import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import '../widgets/doodle_background.dart';

/// Digits of equal width, so money and quantities line up in columns and do not
/// jump when they change: `theme.textTheme.titleMedium?.tabular`.
extension TabularFigures on TextStyle {
  TextStyle get tabular => copyWith(
        fontFeatures: [
          ...?fontFeatures?.where((f) => f.feature != 'tnum'),
          const FontFeature.tabularFigures(),
        ],
      );
}

class AppTheme {
  /// Teenti orange, sampled from the splash design (#D84D1F).
  static const Color brand = Color(0xFFD84D1F);

  /// The one type scale for both themes: base 14, ratio 1.2, nothing below 12.
  /// No font family, so each platform keeps its own.
  static final TextTheme textTheme = TextTheme(
    // displayLarge and displayMedium are not in the scale: same as displaySmall.
    displayLarge: _role(35, FontWeight.w700, 1.15),
    displayMedium: _role(35, FontWeight.w700, 1.15),
    displaySmall: _role(35, FontWeight.w700, 1.15),
    // headlineLarge is not in the scale: same as headlineMedium.
    headlineLarge: _role(29, FontWeight.w700, 1.2),
    headlineMedium: _role(29, FontWeight.w700, 1.2),
    headlineSmall: _role(24, FontWeight.w700, 1.25),
    titleLarge: _role(20, FontWeight.w600, 1.3),
    titleMedium: _role(17, FontWeight.w600, 1.3),
    titleSmall: _role(14, FontWeight.w600, 1.4),
    bodyLarge: _role(17, FontWeight.w400, 1.4),
    bodyMedium: _role(14, FontWeight.w400, 1.45),
    bodySmall: _role(12, FontWeight.w400, 1.4),
    labelLarge: _role(14, FontWeight.w600, 1.3),
    labelMedium: _role(12, FontWeight.w600, 1.3),
    labelSmall: _role(12, FontWeight.w600, 1.3),
  );

  static TextStyle _role(double size, FontWeight weight, double height) =>
      TextStyle(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: 0,
        // Needed where a component uses the style without Material's defaults.
        textBaseline: TextBaseline.alphabetic,
        leadingDistribution: TextLeadingDistribution.even,
      );

  /// [textTheme] with the platform font and the text colors of [scheme].
  static TextTheme _textFor(ColorScheme scheme) =>
      ThemeData(colorScheme: scheme, textTheme: textTheme).textTheme;

  static ListTileThemeData _listTileTheme(TextTheme text, ColorScheme scheme) =>
      ListTileThemeData(
        titleTextStyle: text.titleSmall,
        subtitleTextStyle:
            text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        leadingAndTrailingTextStyle: text.titleSmall,
      );

  /// Taller than Material's 56, so the screen title sits lower with space above.
  static const double _toolbarHeight = 76;

  /// Input text roles. They have no color on purpose: Material then keeps its
  /// own focused, error and disabled colors.
  static final InputDecorationTheme _inputText = InputDecorationTheme(
    labelStyle: textTheme.bodyMedium,
    // Material draws it at 75%, so 17 here is about 13 on the screen.
    floatingLabelStyle: textTheme.bodyLarge,
    hintStyle: textTheme.bodyMedium,
    helperStyle: textTheme.bodySmall,
    errorStyle: textTheme.bodySmall,
    counterStyle: textTheme.bodySmall,
  );

  // Made once: working out the colors is slow, and the app asks for both themes
  // on every change.
  static final ThemeData light = _light();
  static final ThemeData dark = _dark();

  /// Each page has the doodle behind it, so the scaffolds are see-through.
  static const _pageTransitions = PageTransitionsTheme(builders: {
    TargetPlatform.android:
        DoodleTransitionsBuilder(PredictiveBackPageTransitionsBuilder()),
    TargetPlatform.iOS:
        DoodleTransitionsBuilder(CupertinoPageTransitionsBuilder()),
  });

  static ThemeData _light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      primary: brand,
      secondary: brand,
    );
    final text = _textFor(scheme);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      listTileTheme: _listTileTheme(text, scheme),
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        toolbarHeight: _toolbarHeight,
        scrolledUnderElevation: 2,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        iconTheme: const IconThemeData(color: Color(0xFF1F2937)),
        titleTextStyle:
            text.headlineSmall?.copyWith(color: const Color(0xFF1F2937)),
      ),
      inputDecorationTheme: _inputText.copyWith(
        filled: true, // the doodle would show through
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade400),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brand, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand,
          side: const BorderSide(color: brand, width: 1.5),
          minimumSize: const Size.fromHeight(48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brand,
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: brand,
        foregroundColor: Colors.white,
        elevation: 4,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow, // a light tint of the brand
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 8,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: brand.withValues(alpha: 0.16),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: brand, size: 24);
          }
          return IconThemeData(color: Colors.grey.shade600, size: 24);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return text.labelMedium?.copyWith(color: brand);
          }
          return text.labelMedium?.copyWith(color: Colors.grey.shade600);
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey.shade100,
        selectedColor: brand,
        secondarySelectedColor: brand,
        checkmarkColor: Colors.white,
        side: BorderSide(color: Colors.grey.shade300),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: text.labelLarge?.copyWith(color: Colors.grey.shade800),
        secondaryLabelStyle: text.labelLarge?.copyWith(color: Colors.white),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return brand;
            }
            return Colors.white; // not see-through: the doodle is behind it
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return Colors.white;
            }
            return Colors.grey.shade800;
          }),
          side: WidgetStateProperty.all(
            BorderSide(color: Colors.grey.shade300),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData _dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.dark,
      primary: brand,
      secondary: brand,
    );
    final text = _textFor(scheme);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      listTileTheme: _listTileTheme(text, scheme),
      scaffoldBackgroundColor: Colors.transparent,
      pageTransitionsTheme: _pageTransitions,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        toolbarHeight: _toolbarHeight,
        scrolledUnderElevation: 2,
        titleTextStyle: text.headlineSmall,
      ),
      inputDecorationTheme: _inputText.copyWith(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: brand, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brand,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brand,
          side: const BorderSide(color: brand, width: 1.5),
          minimumSize: const Size.fromHeight(48),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade800),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 8,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        indicatorColor: brand.withValues(alpha: 0.25),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return text.labelMedium?.copyWith(color: scheme.onSurface);
          }
          return text.labelMedium?.copyWith(color: scheme.onSurfaceVariant);
        }),
      ),
      chipTheme: ChipThemeData(
        labelStyle: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
        secondaryLabelStyle:
            text.labelLarge?.copyWith(color: scheme.onSecondaryContainer),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(textStyle: text.labelLarge),
      ),
    );
  }

  static ThemeData get lightTheme => light;
  static ThemeData get darkTheme => dark;
}
