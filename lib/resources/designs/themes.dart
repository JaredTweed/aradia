import 'package:flutter/material.dart';

/// Shared Material 3 Expressive styles used by the library and player.
class Themes {
  static const brandSeed = Color(0xFF7594C8);
  static const smallShape = 8.0;
  static const mediumShape = 12.0;
  static const largeShape = 16.0;
  static const extraLargeShape = 28.0;

  static final lightTheme = expressive(Brightness.light);
  static final darkTheme = expressive(Brightness.dark);

  static ThemeData expressive(Brightness brightness,
          {Color seed = brandSeed}) =>
      fromScheme(ColorScheme.fromSeed(
        seedColor: seed,
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.expressive,
      ));

  static ButtonStyle surfaceIconButton(ColorScheme colors) =>
      IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerHighest,
        foregroundColor: colors.onSurface,
      );

  static ThemeData fromScheme(ColorScheme colors) {
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    TextStyle? emphasize(TextStyle? style) =>
        style?.copyWith(fontWeight: FontWeight.w600);
    final text = base.textTheme.copyWith(
      displaySmall: emphasize(base.textTheme.displaySmall),
      headlineLarge: emphasize(base.textTheme.headlineLarge),
      headlineMedium: emphasize(base.textTheme.headlineMedium),
      headlineSmall: emphasize(base.textTheme.headlineSmall),
      titleLarge: emphasize(base.textTheme.titleLarge),
      labelLarge: emphasize(base.textTheme.labelLarge),
    );
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: WidgetStateColor.resolveWith((states) =>
            states.contains(WidgetState.scrolledUnder)
                ? colors.surfaceContainer
                : colors.surface),
        foregroundColor: colors.onSurface,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(largeShape)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(titleTextStyle: text.headlineSmall),
      bottomSheetTheme: const BottomSheetThemeData(showDragHandle: true),
      popupMenuTheme: const PopupMenuThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(smallShape)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
      searchBarTheme: SearchBarThemeData(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
        elevation: const WidgetStatePropertyAll(0),
        constraints: const BoxConstraints(minHeight: 48),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        selectedColor: colors.secondaryContainer,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      sliderTheme: const SliderThemeData(
        // Opt in to the new component defaults on Flutter 3.35.
        // ignore: deprecated_member_use
        year2023: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) &&
                      !states.contains(WidgetState.disabled)
                  ? colors.primaryContainer
                  : null),
          foregroundColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) &&
                      !states.contains(WidgetState.disabled)
                  ? colors.onPrimaryContainer
                  : null),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        linearTrackColor: colors.surfaceContainerHighest,
        // ignore: deprecated_member_use
        year2023: false,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      }),
    );
  }
}
