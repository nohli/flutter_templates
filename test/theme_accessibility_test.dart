import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/app/app_theme.dart';
import 'package:templates/features/templates/dating_app/dating_app_theme.dart';
import 'package:templates/features/templates/dating_app/dating_home_screen.dart';
import 'package:templates/features/templates/design_course/design_course_app_theme.dart';
import 'package:templates/features/templates/design_course/course_info_screen.dart';
import 'package:templates/features/templates/design_course/home_design_course.dart';
import 'package:templates/features/templates/design_course/models/category.dart' as samples;
import 'package:templates/features/templates/finance_app/finance_app_theme.dart';
import 'package:templates/features/templates/finance_app/finance_home_screen.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_home_screen.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_theme.dart';
import 'package:templates/features/templates/hotel_booking/hotel_app_theme.dart';
import 'package:templates/features/templates/hotel_booking/filters_screen.dart';
import 'package:templates/features/templates/hotel_booking/hotel_home_screen.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart';

import 'localized_test_app.dart';
import 'painted_text_contrast.dart';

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

  testWidgets('opened navigation drawer meets text contrast guidelines', (WidgetTester tester) async {
    await tester.pumpWidget(const UiTemplatesApp());
    await tester.pump();

    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();

    final labels = find.byType(Text).hitTestable();
    expect(labels, findsWidgets);
    await expectLater(tester, meetsGuideline(PaintedTextContrastGuideline(labels)));
  });

  testWidgets('gallery follows the system appearance until the user chooses a mode', (WidgetTester tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpWidget(const UiTemplatesApp());
    await tester.pump();

    final galleryTheme = Theme.of(tester.element(find.byTooltip(english.appearanceLabel(english.systemAppearance))));
    expect(galleryTheme.brightness, Brightness.dark);
  });

  testWidgets('template surfaces inherit their accessible semantic themes', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

    _evictAssets(_designAssets);
    await _pumpThemedScreen(tester, const DesignCourseHomeScreen());
    await tester.pump(const Duration(seconds: 2));
    _expectTemplateTheme(tester, find.text(english.category), DesignCourseAppTheme.build());
    await _expectAccessible(tester, contrast: PaintedTextContrastGuideline(find.byType(Text).hitTestable()));

    _evictAssets(_hotelAssets);
    await _pumpThemedScreen(tester, const HotelHomeScreen());
    await tester.pump(const Duration(seconds: 2));
    _expectTemplateTheme(tester, find.text(english.explore), HotelAppTheme.build());
    await _expectAccessible(tester);

    _evictAssets(_fitnessAssets);
    await _pumpThemedScreen(tester, const FitnessAppHomeScreen());
    await tester.pump(const Duration(seconds: 2));
    _expectTemplateTheme(tester, find.bySemanticsLabel(english.diary).first, FitnessAppTheme.build());
    await _expectAccessible(tester);

    await _pumpThemedScreen(tester, const FinanceHomeScreen());
    _expectTemplateTheme(tester, find.text(english.overview), FinanceAppTheme.build());
    await _expectAccessible(tester);

    await _pumpThemedScreen(tester, const DatingHomeScreen());
    _expectTemplateTheme(tester, find.text(english.dating), DatingAppTheme.build());
    await _expectAccessible(tester);
    semantics.dispose();
  });

  for (final appearance in [AppAppearance.light, AppAppearance.dark]) {
    testWidgets('course labels and prices stay readable in ${appearance.name} appearance', (tester) async {
      addTearDown(tester.view.reset);
      _evictAssets(_designAssets);
      await _pumpThemedScreen(tester, DesignCourseHomeScreen(appearance: appearance));
      await tester.pumpAndSettle();

      expect(find.text(english.coding), findsOneWidget);
      expect(find.text(english.basicUi), findsOneWidget);

      final course = samples.Category.categoryList(english).first;
      final price = english.money(course.money, 'USD', decimalDigits: 0);
      expect(find.text(price), findsWidgets);
      await expectLater(tester, meetsGuideline(PaintedTextContrastGuideline(find.byType(Text).hitTestable())));

      await tester.tap(find.text(course.title).first);
      await tester.pumpAndSettle();
      expect(find.byType(CourseInfoScreen), findsOneWidget);
      await tester.ensureVisible(find.text(price).first);
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(PaintedTextContrastGuideline(find.byType(Text).hitTestable())));
      expect(tester.takeException(), isNull);
    });
  }

  for (final appearance in [AppAppearance.light, AppAppearance.dark]) {
    testWidgets('large Greek category labels stay inside ${appearance.name} buttons', (tester) async {
      addTearDown(tester.view.reset);
      _evictAssets(_designAssets);
      await _pumpThemedScreen(
        tester,
        DesignCourseHomeScreen(appearance: appearance),
        size: const Size(375, 667),
        textScale: 1.5,
        locale: const Locale('el'),
      );
      await tester.pumpAndSettle();

      final coding = lookupAppLocalizations(const Locale('el')).coding;
      final label = find.text(coding);
      final button = find.ancestor(of: label, matching: find.byType(InkWell));
      expect(button, findsOneWidget);
      final bounds = tester.getRect(button);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: coding.length));
      for (final box in boxes) {
        final topLeft = paragraph.localToGlobal(Offset(box.left, box.top));
        final bottomRight = paragraph.localToGlobal(Offset(box.right, box.bottom));
        expect(bounds.contains(topLeft), isTrue);
        expect(bounds.contains(bottomRight - const Offset(.01, .01)), isTrue);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('template surfaces stay usable at compact maximum text size', (WidgetTester tester) async {
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

    _evictAssets(_designAssets);
    await _pumpThemedScreen(tester, const DesignCourseHomeScreen(), size: const Size(320, 568), textScale: 3.2);
    await tester.pump(const Duration(seconds: 2));
    _expectNoLayoutException(tester);
    expect(find.text(english.category), findsOneWidget);
    expect(find.text(english.popularCourse), findsOneWidget);

    _evictAssets(_hotelAssets);
    await _pumpThemedScreen(tester, const HotelHomeScreen(), size: const Size(320, 568), textScale: 3.2);
    await tester.pump(const Duration(seconds: 2));
    _expectNoLayoutException(tester);
    final hotelScroll = find.descendant(of: find.byType(HotelHomeScreen), matching: find.byType(Scrollable)).first;
    await tester.dragUntilVisible(find.text(english.filter), hotelScroll, const Offset(0, -180));
    await tester.pump();
    _expectNoLayoutException(tester);
    expect(find.text(english.filter).hitTestable(), findsOneWidget);

    _evictAssets(_fitnessAssets);
    await _pumpThemedScreen(tester, const FitnessAppHomeScreen(), size: const Size(320, 568), textScale: 3.2);
    await tester.pump(const Duration(seconds: 2));
    _expectNoLayoutException(tester);
    final diaryList = find.descendant(of: find.byType(FitnessAppHomeScreen), matching: find.byType(Scrollable)).first;
    await tester.dragUntilVisible(find.text(english.water), diaryList, const Offset(0, -180));
    await tester.pump();
    _expectNoLayoutException(tester);
    expect(find.text(english.water).hitTestable(), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();
    final trainingList = find
        .descendant(of: find.byType(FitnessAppHomeScreen), matching: find.byType(Scrollable))
        .first;
    await tester.dragUntilVisible(find.text(english.areaOfFocus), trainingList, const Offset(0, -180));
    await tester.pump();
    _expectNoLayoutException(tester);
    expect(find.text(english.areaOfFocus).hitTestable(), findsOneWidget);

    await _pumpThemedScreen(tester, const FinanceHomeScreen(), size: const Size(320, 568), textScale: 3.2);
    _expectNoLayoutException(tester);
    expect(find.text(english.overview), findsOneWidget);
  });

  testWidgets('hotel filters remain readable and operable at compact maximum text size', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(tester.view.reset);
    _evictAssets(_hotelAssets);
    await _pumpThemedScreen(tester, const HotelHomeScreen(), size: const Size(320, 568), textScale: 3.2);
    await tester.pump(const Duration(seconds: 2));

    final hotelScroll = find.descendant(of: find.byType(HotelHomeScreen), matching: find.byType(Scrollable)).first;
    await tester.dragUntilVisible(find.text(english.filter), hotelScroll, const Offset(0, -180));
    await tester.pump();
    final filterButton = find.text(english.filter).hitTestable();
    expect(filterButton, findsOneWidget);
    await tester.tap(filterButton);
    await tester.pumpAndSettle();

    expect(find.byType(FiltersScreen), findsOneWidget);
    expect(tester.getRect(find.byTooltip(english.closeFilters)).shortestSide, greaterThanOrEqualTo(48));
    expect(tester.getRect(find.widgetWithText(FilledButton, english.apply)).height, greaterThanOrEqualTo(48));
    _expectNoLayoutException(tester);

    final filtersScroll = find.descendant(of: find.byType(FiltersScreen), matching: find.byType(Scrollable)).first;
    for (final label in <String>[
      english.priceFor1Night,
      english.popularFilters,
      english.distanceFromCityCenter,
      english.typeOfAccommodation,
    ]) {
      await tester.dragUntilVisible(find.text(label), filtersScroll, const Offset(0, -160));
      await tester.pump();
      expect(find.text(label).hitTestable(), findsOneWidget);
      _expectNoLayoutException(tester);
    }

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await tester.tap(find.byTooltip(english.closeFilters));
    await tester.pumpAndSettle();
    expect(find.byType(HotelHomeScreen), findsOneWidget);
    semantics.dispose();
  });
}

Future<void> _pumpThemedScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(430, 932),
  double textScale = 1,
  Locale locale = const Locale('en'),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  final mediaQuery = MediaQueryData.fromView(tester.view)
      .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: true);

  await tester.pumpWidget(
    LocalizedTestApp(
      theme: AppTheme.build(),
      locale: locale,
      home: MediaQuery(
        data: mediaQuery,
        child: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pump();
}

void _expectTemplateTheme(WidgetTester tester, Finder finder, ThemeData expected) {
  expect(tester.takeException(), isNull, reason: finder.toString());
  final actual = Theme.of(tester.element(finder));
  expect(actual.brightness, expected.brightness);
  expect(actual.useMaterial3, expected.useMaterial3);
  expect(actual.platform, defaultTargetPlatform);
  expect(actual.colorScheme.primary, expected.colorScheme.primary);
  expect(actual.textTheme.bodyMedium?.fontFamily, expected.textTheme.bodyMedium?.fontFamily);
}

Future<void> _expectAccessible(WidgetTester tester, {AccessibilityGuideline contrast = textContrastGuideline}) async {
  await expectLater(tester, meetsGuideline(contrast));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
}

void _expectContrast(String name, Color foreground, Color background, double minimum) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance ? foregroundLuminance : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance ? backgroundLuminance : foregroundLuminance;
  final ratio = (lighter + 0.05) / (darker + 0.05);

  expect(ratio, greaterThanOrEqualTo(minimum), reason: '$name measured ${ratio.toStringAsFixed(2)}:1');
}

void _expectNoLayoutException(WidgetTester tester) {
  expect(tester.takeException(), isNull);
}

void _evictAssets(Iterable<String> assets) {
  for (final asset in assets) {
    rootBundle.evict(asset);
  }
}

const _designAssets = <String>[
  'assets/design_course/interFace1.png',
  'assets/design_course/interFace2.png',
  'assets/design_course/interFace3.png',
  'assets/design_course/interFace4.png',
  'assets/design_course/userImage.png',
];

const _hotelAssets = <String>[
  'assets/hotel/hotel_1.png',
  'assets/hotel/hotel_2.png',
  'assets/hotel/hotel_3.png',
  'assets/hotel/hotel_4.png',
  'assets/hotel/hotel_5.png',
];

const _fitnessAssets = <String>[
  'assets/fitness_app/eaten.png',
  'assets/fitness_app/burned.png',
  'assets/fitness_app/breakfast.png',
  'assets/fitness_app/lunch.png',
  'assets/fitness_app/snack.png',
  'assets/fitness_app/dinner.png',
  'assets/fitness_app/tab_1.png',
  'assets/fitness_app/tab_1s.png',
  'assets/fitness_app/tab_2.png',
  'assets/fitness_app/tab_2s.png',
  'assets/fitness_app/tab_3.png',
  'assets/fitness_app/tab_3s.png',
  'assets/fitness_app/tab_4.png',
  'assets/fitness_app/tab_4s.png',
  'assets/fitness_app/bottle.png',
  'assets/fitness_app/bell.png',
  'assets/fitness_app/glass.png',
  'assets/fitness_app/runner.png',
  'assets/fitness_app/back.png',
  'assets/fitness_app/area1.png',
  'assets/fitness_app/area2.png',
  'assets/fitness_app/area3.png',
];
