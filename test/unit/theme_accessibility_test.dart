import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:templates/app/app_theme.dart';
import 'package:templates/features/templates/banking_super_app/banking_app_theme.dart';
import 'package:templates/features/templates/channel_messenger/channel_messenger_theme.dart';
import 'package:templates/features/templates/dating_app/dating_app_theme.dart';
import 'package:templates/features/templates/design_course/design_course_app_theme.dart';
import 'package:templates/features/templates/finance_app/finance_app_theme.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_theme.dart';
import 'package:templates/features/templates/hotel_booking/hotel_app_theme.dart';
import 'package:templates/features/templates/language_learning/language_learning_theme.dart';
import 'package:templates/features/templates/private_messenger/private_messenger_theme.dart';
import 'package:templates/features/templates/social_feed/social_feed_theme.dart';

void main() {
  test('template themes keep accessible semantic color roles', () {
    final cases = <({String name, ThemeData Function() build})>[
      (name: 'App', build: AppTheme.build),
      (name: 'Design Course', build: DesignCourseAppTheme.build),
      (name: 'Hotel', build: HotelAppTheme.build),
      (name: 'Fitness', build: FitnessAppTheme.build),
      (name: 'Finance', build: FinanceAppTheme.build),
      (name: 'Dating', build: DatingAppTheme.build),
    ];

    for (final themeCase in cases) {
      final theme = themeCase.build();
      final colors = theme.colorScheme;

      expect(theme.platform, defaultTargetPlatform, reason: themeCase.name);
      _expectContrast('${themeCase.name} onSurface/surface', colors.onSurface, colors.surface, 4.5);
      _expectContrast('${themeCase.name} onPrimary/primary', colors.onPrimary, colors.primary, 4.5);
      _expectContrast('${themeCase.name} onError/error', colors.onError, colors.error, 4.5);
      _expectContrast('${themeCase.name} outline/surface', colors.outline, colors.surface, 3);
    }
  });

  test('template themes follow the runtime platform', () {
    final originalPlatform = debugDefaultTargetPlatformOverride;
    addTearDown(() => debugDefaultTargetPlatformOverride = originalPlatform);

    for (final TargetPlatform platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(AppTheme.build().platform, platform);
      expect(DesignCourseAppTheme.build().platform, platform);
      expect(HotelAppTheme.build().platform, platform);
      expect(FitnessAppTheme.build().platform, platform);
      expect(FinanceAppTheme.build().platform, platform);
      expect(DatingAppTheme.build().platform, platform);
    }
  });

  test('banking palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = BankingAppTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  test('channel messenger palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = ChannelMessengerTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  test('Hotel theme keeps readable actions', () {
    final colors = HotelAppTheme.build().colorScheme;

    expect(_contrastRatio(colors.secondary, colors.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
  });

  test('Hotel dark theme keeps readable text and controls', () {
    final theme = HotelAppTheme.build(Brightness.dark);
    final colors = theme.colorScheme;

    expect(theme.brightness, Brightness.dark);
    expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
  });

  test('language palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = LanguageLearningTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  test('private messenger palettes keep text and controls readable', () {
    for (final brightness in Brightness.values) {
      final colors = PrivateMessengerTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  test('social feed palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = SocialFeedTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  test('Design Course dark palette keeps readable text and controls', () {
    final theme = DesignCourseAppTheme.build(Brightness.dark);
    final colors = theme.colorScheme;

    expect(theme.brightness, Brightness.dark);
    expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
  });
}

void _expectContrast(String name, Color foreground, Color background, double minimum) {
  expect(_contrastRatio(foreground, background), greaterThanOrEqualTo(minimum), reason: name);
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance >= backgroundLuminance ? foregroundLuminance : backgroundLuminance;
  final darker = foregroundLuminance >= backgroundLuminance ? backgroundLuminance : foregroundLuminance;

  return (lighter + 0.05) / (darker + 0.05);
}
