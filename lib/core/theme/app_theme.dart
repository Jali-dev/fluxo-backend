import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const graphite = Color(0xFF0D1418);
  static const surface = Color(0xFF10191E);
  static const elevatedSurface = Color(0xFF172127);
  static const outline = Color(0xFF2B373D);
  static const mutedTurquoise = Color(0xFF73D6C4);

  static ThemeData dark() {
    const colors = ColorScheme.dark(
      primary: mutedTurquoise,
      onPrimary: Color(0xFF071412),
      secondary: Color(0xFFA8B4B9),
      onSecondary: graphite,
      error: Color(0xFFFF7168),
      onError: graphite,
      surface: surface,
      onSurface: Colors.white,
      surfaceContainerHighest: elevatedSurface,
      outline: outline,
      outlineVariant: Color(0xFF202B31),
    );

    const textTheme = TextTheme(
      headlineMedium: TextStyle(
        color: Colors.white,
        fontSize: 28,
        height: 1.15,
        fontWeight: FontWeight.w600,
      ),
      titleLarge: TextStyle(
        color: Colors.white,
        fontSize: 20,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      titleMedium: TextStyle(
        color: Colors.white,
        fontSize: 16,
        height: 1.3,
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: TextStyle(
        color: Color(0xFFAFBBC0),
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
      ),
      labelLarge: TextStyle(
        color: Colors.white,
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
    );

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: colors,
      scaffoldBackgroundColor: graphite,
      canvasColor: graphite,
      textTheme: textTheme,
      useMaterial3: true,
      splashFactory: NoSplash.splashFactory,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: elevatedSurface,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          backgroundColor: Colors.white,
          foregroundColor: graphite,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: Colors.white,
          side: const BorderSide(color: outline),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size.square(48),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: surface,
        indicatorColor: mutedTurquoise.withAlpha(31),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.bodyMedium?.copyWith(
            color: selected ? Colors.white : const Color(0xFF7D898E),
            fontSize: 12,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? Colors.white : const Color(0xFF7D898E),
            size: 24,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: elevatedSurface,
        hintStyle: textTheme.bodyMedium,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: mutedTurquoise),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: mutedTurquoise,
        linearTrackColor: outline,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: Colors.white,
        inactiveTrackColor: outline,
        thumbColor: Colors.white,
        overlayColor: Color(0x1FFFFFFF),
        trackHeight: 3,
      ),
      dividerTheme: const DividerThemeData(color: outline, thickness: 1),
    );
  }
}
