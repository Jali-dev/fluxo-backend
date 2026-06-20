import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluxo/core/theme/app_theme.dart';

void main() {
  test('uses the approved restrained dark color system', () {
    final theme = AppTheme.dark();

    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF0D1418));
    expect(theme.colorScheme.primary, const Color(0xFF73D6C4));
    expect(theme.colorScheme.onSurface, Colors.white);
    expect(theme.splashFactory, NoSplash.splashFactory);
  });

  test('keeps navigation and progress treatments visually quiet', () {
    final theme = AppTheme.dark();

    expect(theme.navigationBarTheme.backgroundColor, const Color(0xFF10191E));
    expect(
      theme.navigationBarTheme.indicatorColor,
      const Color(0x1F73D6C4),
    );
    expect(theme.progressIndicatorTheme.color, const Color(0xFF73D6C4));
    expect(theme.sliderTheme.activeTrackColor, Colors.white);
  });
}
