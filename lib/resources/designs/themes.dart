import 'package:flutter/material.dart';

/// Shared visual language for the library, player tools, and every dialog.
class Themes {
  static final lightTheme = _build(Brightness.light);
  static final darkTheme = _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7594C8),
      brightness: brightness,
    ).copyWith(
      primary: dark ? const Color(0xFFAEC8FF) : const Color(0xFF375C97),
      onPrimary: dark ? const Color(0xFF102F60) : Colors.white,
      primaryContainer:
          dark ? const Color(0xFF293A59) : const Color(0xFFDCE7FF),
      onPrimaryContainer:
          dark ? const Color(0xFFDCE7FF) : const Color(0xFF142F57),
      secondaryContainer:
          dark ? const Color(0xFF303747) : const Color(0xFFE1E6F1),
      onSecondaryContainer:
          dark ? const Color(0xFFE1E6F1) : const Color(0xFF252E40),
      surface: dark ? const Color(0xFF0D0F13) : const Color(0xFFF9F9FF),
      surfaceContainerLowest: dark ? const Color(0xFF090B0E) : Colors.white,
      surfaceContainerLow:
          dark ? const Color(0xFF15181E) : const Color(0xFFF2F3FA),
      surfaceContainer:
          dark ? const Color(0xFF191C23) : const Color(0xFFECEEF6),
      surfaceContainerHigh:
          dark ? const Color(0xFF20232B) : const Color(0xFFE6E8F0),
      surfaceContainerHighest:
          dark ? const Color(0xFF2B2F39) : const Color(0xFFDFE2EC),
      onSurface: dark ? const Color(0xFFE3E4ED) : const Color(0xFF1B1D25),
      onSurfaceVariant:
          dark ? const Color(0xFFAFB2C0) : const Color(0xFF555B6A),
      outlineVariant: dark ? const Color(0xFF373D4A) : const Color(0xFFD2D6E2),
      surfaceTint: Colors.transparent,
    );
    final base =
        ThemeData(useMaterial3: true, colorScheme: colors, fontFamily: 'Lato');
    TextStyle heading(TextStyle? style) =>
        (style ?? const TextStyle()).copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w400,
            color: colors.onSurface);
    final text = base.textTheme.copyWith(
      displaySmall: heading(base.textTheme.displaySmall),
      headlineLarge: heading(base.textTheme.headlineLarge),
      headlineMedium: heading(base.textTheme.headlineMedium),
      headlineSmall: heading(base.textTheme.headlineSmall),
      titleLarge: heading(base.textTheme.titleLarge),
    );
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: colors.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: shape,
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        titleTextStyle: text.headlineSmall,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceContainerHigh,
        modalBackgroundColor: colors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colors.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 2,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colors.onSurfaceVariant,
        textColor: colors.onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceContainerHigh,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(32),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(32),
            borderSide: BorderSide.none),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: colors.surfaceContainerHigh,
        selectedColor: colors.secondaryContainer,
        labelStyle: TextStyle(color: colors.onSurface),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48), shape: const StadiumBorder())),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              elevation: 0,
              backgroundColor: colors.secondaryContainer,
              foregroundColor: colors.onSecondaryContainer,
              minimumSize: const Size(48, 48),
              shape: const StadiumBorder())),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
              minimumSize: const Size(48, 48), shape: const StadiumBorder())),
      dividerTheme: DividerThemeData(
          color: colors.outlineVariant.withValues(alpha: 0.4), space: 24),
      snackBarTheme:
          const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      // Material 3 expressive sliders use a vertical handle and a gapped track.
      sliderTheme: const SliderThemeData(
        thumbShape: HandleThumbShape(),
        trackShape: GappedSliderTrackShape(),
        thumbSize: WidgetStatePropertyAll(Size(4, 24)),
        trackHeight: 6,
        trackGap: 4,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.primary),
    );
  }
}
