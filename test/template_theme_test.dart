import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/features/templates/shared/template_theme.dart';

void main() {
  test('template theme applies the colors and fonts each template supplies', () {
    const colors = ColorScheme.light(
      primary: Color(0xFF405CF5),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF15213D),
    );
    const background = Color(0xFFF1F4FA);
    const indicator = Color(0xFFCFEA6B);

    final theme = buildTemplateTheme(
      colors: colors,
      background: background,
      navigationIndicator: indicator,
      fontFamily: 'WorkSans',
      displayFontFamily: 'SpaceGrotesk',
    );

    expect(theme.colorScheme, colors);
    expect(theme.scaffoldBackgroundColor, background);
    expect(theme.textTheme.bodyMedium?.fontFamily, 'WorkSans');
    expect(theme.textTheme.headlineMedium?.fontFamily, 'SpaceGrotesk');
    expect(theme.appBarTheme.titleTextStyle?.fontFamily, 'SpaceGrotesk');
    expect(theme.navigationBarTheme.indicatorColor, indicator);
  });
}
