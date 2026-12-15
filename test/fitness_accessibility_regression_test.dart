import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_home_screen.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_theme.dart';
import 'package:templates/features/templates/fitness_app/models/meals_list_data.dart';
import 'package:templates/features/templates/fitness_app/my_diary/meals_list_view.dart';
import 'package:templates/features/templates/fitness_app/my_diary/water_view.dart';
import 'package:templates/features/templates/fitness_app/training/training_screen.dart';
import 'package:templates/features/templates/fitness_app/ui_view/area_list_view.dart';
import 'package:templates/features/templates/fitness_app/ui_view/body_measurement.dart';
import 'package:templates/features/templates/fitness_app/ui_view/fitness_section_scaffold.dart';
import 'package:templates/features/templates/fitness_app/ui_view/mediterranean_diet_view.dart';
import 'package:templates/features/templates/fitness_app/ui_view/sample_date_header.dart';
import 'package:templates/features/templates/fitness_app/ui_view/wave_view.dart';

import 'localized_test_app.dart';

void main() {
  test('Fitness dark theme keeps readable text and controls', () {
    final theme = FitnessAppTheme.build(Brightness.dark);
    final colors = theme.colorScheme;

    expect(theme.brightness, Brightness.dark);
    expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
    expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
  });

  testWidgets('Fitness diary, training, and navigation render their dark appearance', (WidgetTester tester) async {
    await _pumpFitnessScreen(
      tester,
      const FitnessAppHomeScreen(appearance: AppAppearance.dark),
      disableAnimations: true,
      wrapWithTheme: false,
    );

    expect(Theme.of(tester.element(find.text(english.myDiary))).brightness, Brightness.dark);
    expect(tester.widget<PhysicalShape>(find.byType(PhysicalShape)).color.computeLuminance(), lessThan(.5));

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();

    expect(find.text(english.training), findsOneWidget);
    expect(Theme.of(tester.element(find.text(english.training))).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sample date header fits the original phone composition', (WidgetTester tester) async {
    await _pumpFitnessScreen(
      tester,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                english.myDiary,
                style: const TextStyle(
                  fontFamily: FitnessAppTheme.fontName,
                  fontWeight: FontWeight.w700,
                  fontSize: 28,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            const SampleDateHeader(),
          ],
        ),
      ),
      size: const Size(402, 874),
      disableAnimations: true,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('the training header leaves the program title visible on a narrow phone', (WidgetTester tester) async {
    await _pumpFitnessScreen(
      tester,
      const FitnessAppHomeScreen(),
      size: const Size(320, 640),
      disableAnimations: true,
      wrapWithTheme: false,
    );

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();

    final heading = find.text(english.training);
    final program = find.text(english.yourProgram);
    expect(program.hitTestable(), findsOneWidget);
    expect(tester.getRect(heading).bottom, lessThan(tester.getRect(program).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitness section header follows the shared scroll states', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);

    await _pumpFitnessScreen(
      tester,
      FitnessSectionScaffold(
        title: 'Test section',
        animation: controller,
        sections: const <Widget>[SizedBox(height: 1200)],
      ),
    );

    final scrollable = find.descendant(of: find.byType(FitnessSectionScaffold), matching: find.byType(Scrollable));
    final scrollState = tester.state<ScrollableState>(scrollable);
    expect(_headerOpacity(tester), 0);

    scrollState.position.jumpTo(1);
    await tester.pump();
    expect(_headerOpacity(tester), inExclusiveRange(0, 1));

    scrollState.position.jumpTo(600);
    await tester.pump();
    expect(_headerOpacity(tester), 1);

    scrollState.position.jumpTo(0);
    await tester.pump();
    expect(_headerOpacity(tester), 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('diet summary preserves its compact and large-text layouts', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    _evictAssets(<String>['assets/fitness_app/eaten.png', 'assets/fitness_app/burned.png']);

    for (final scenario in const <({Size size, double textScale})>[
      (size: Size(390, 844), textScale: 1),
      (size: Size(402, 874), textScale: 1),
      (size: Size(320, 1200), textScale: 3.2),
    ]) {
      await _pumpFitnessScreen(
        tester,
        SingleChildScrollView(
          child: MediterraneanDietView(animation: controller, macroAnimation: controller),
        ),
        size: scenario.size,
        textScale: scenario.textScale,
        disableAnimations: true,
      );

      expect(find.text('1,503'), findsOneWidget);
      expect(find.text(english.sample30gLeft), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('body measurements honor every enlarged text scale without shrinking it', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);

    for (final textScale in <double>[1.3, 1.9, 3.2]) {
      await _pumpFitnessScreen(
        tester,
        SingleChildScrollView(child: BodyMeasurementView(animation: controller)),
        size: const Size(320, 900),
        textScale: textScale,
        disableAnimations: true,
      );

      expect(find.text('206.8'), findsOneWidget);
      expect(find.text(english.lbs), findsOneWidget);
      expect(find.text(english.sample273Bmi), findsOneWidget);
      expect(find.text(english.connectedSmartScale), findsOneWidget);
      expect(find.byType(FittedBox), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('water summary preserves its compact and large-text layouts', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    _evictAssets(<String>['assets/fitness_app/bell.png']);

    for (final textScale in <double>[1, 3.2]) {
      await _pumpFitnessScreen(
        tester,
        SingleChildScrollView(child: WaterView(animation: controller)),
        size: textScale == 1 ? const Size(402, 874) : const Size(320, 900),
        textScale: textScale,
        disableAnimations: true,
      );

      expect(find.text('2,100'), findsOneWidget);
      expect(find.text(english.yourBottleIsEmptyRefillIt), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('large-text meal cards retain the accessible contrast surface', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    _evictAssets(<String>['assets/fitness_app/breakfast.png']);

    await _pumpFitnessScreen(
      tester,
      SizedBox(
        width: 320,
        height: 600,
        child: MealsView(mealsListData: MealsListData.samples(english).first, animation: controller),
      ),
      size: const Size(320, 700),
      textScale: 3.2,
      disableAnimations: true,
    );

    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(tester.takeException(), isNull);
  });

  testWidgets('meal list renders every declared sample through its real horizontal catalog', (
    WidgetTester tester,
  ) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    _evictAssets(MealsListData.samples(english).map((MealsListData meal) => meal.imagePath));

    await _pumpFitnessScreen(
      tester,
      SizedBox(width: 320, child: MealsListView(mainScreenAnimation: controller)),
      disableAnimations: true,
    );

    final horizontalList = find.byWidgetPredicate(
      (Widget widget) => widget is Scrollable && widget.axisDirection == AxisDirection.right,
    );
    expect(horizontalList, findsOneWidget);
    for (final MealsListData meal in MealsListData.samples(english)) {
      await tester.scrollUntilVisible(find.text(meal.title), 180, scrollable: horizontalList);
      expect(find.text(meal.title), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    expect(find.text(english.kcal), findsAtLeastNWidgets(1));
    expect(find.byIcon(Icons.add), findsAtLeastNWidgets(1));
  });

  testWidgets('large-text snack and dinner cards expand without shrinking their content', (WidgetTester tester) async {
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    final recommendations = MealsListData.samples(english).where((MealsListData meal) => meal.kcal == 0);
    _evictAssets(recommendations.map((MealsListData meal) => meal.imagePath));

    for (final meal in recommendations) {
      await _pumpFitnessScreen(
        tester,
        SizedBox(
          width: 320,
          height: 700,
          child: MealsView(key: ValueKey<String>(meal.title), mealsListData: meal, animation: controller),
        ),
        textScale: 3.2,
        disableAnimations: true,
      );

      final mealCard = find.byType(MealsView);
      expect(
        find.descendant(of: mealCard, matching: find.byType(FittedBox)),
        findsNothing,
        reason: meal.title,
      );
      expect(
        find.descendant(of: mealCard, matching: find.byIcon(Icons.add)),
        findsOneWidget,
        reason: meal.title,
      );
      expect(find.text(meal.title), findsOneWidget);
      expect(tester.takeException(), isNull, reason: meal.title);
    }
  });

  testWidgets('training schedules every entrance before the final frame', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/fitness_app/runner.png',
      'assets/fitness_app/back.png',
      'assets/fitness_app/area1.png',
      'assets/fitness_app/area2.png',
      'assets/fitness_app/area3.png',
    ]);
    final controller = AnimationController(vsync: tester)..value = 0.9;
    addTearDown(controller.dispose);

    await _pumpFitnessScreen(tester, TrainingScreen(animation: controller), size: const Size(430, 1800));

    final area = find.byType(AreaListView);
    expect(area, findsOneWidget);
    final entrance = tester.widget<FadeTransition>(
      find.descendant(of: area, matching: find.byType(FadeTransition)).first,
    );
    expect(entrance.opacity.value, greaterThan(0));
    expect(entrance.opacity.value, lessThan(1));

    final translation = tester.widget<Transform>(find.descendant(of: area, matching: find.byType(Transform)).first);
    expect(translation.transform.getTranslation().y, greaterThan(0));

    controller.value = 1;
    await tester.pump();

    final settledEntrance = tester.widget<FadeTransition>(
      find.descendant(of: area, matching: find.byType(FadeTransition)).first,
    );
    final settledTranslation = tester.widget<Transform>(
      find.descendant(of: area, matching: find.byType(Transform)).first,
    );
    expect(settledEntrance.opacity.value, 1);
    expect(settledTranslation.transform.getTranslation().y, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('water wave keeps moving inside its bottle and stops when removed', (WidgetTester tester) async {
    _evictAssets(<String>['assets/fitness_app/bottle.png']);
    await _pumpFitnessScreen(tester, const SizedBox(width: 60, height: 160, child: WaveView(percentageValue: 60)));

    final levels = <double>[_firstWaveY(tester)];
    for (var step = 0; step < 8; step++) {
      await tester.pump(const Duration(milliseconds: 250));
      levels.add(_firstWaveY(tester));
    }

    expect(levels.toSet(), hasLength(greaterThan(1)));
    expect(levels, everyElement(inInclusiveRange(0, 160)));
    expect(tester.takeException(), isNull);

    await _pumpFitnessScreen(tester, const SizedBox());
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduced-motion water level updates with a changed percentage', (WidgetTester tester) async {
    _evictAssets(<String>['assets/fitness_app/bottle.png']);
    var percentage = 60.0;
    late StateSetter updateHost;
    await _pumpFitnessScreen(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          updateHost = setState;
          return SizedBox(
            width: 60,
            height: 160,
            child: WaveView(key: const ValueKey<String>('water-level'), percentageValue: percentage),
          );
        },
      ),
      disableAnimations: true,
    );

    final initialLevel = _firstWaveY(tester);
    expect(initialLevel, inInclusiveRange(0, 160));
    updateHost(() => percentage = 80);
    await tester.pump();

    expect(find.text('80'), findsOneWidget);
    expect(_firstWaveY(tester), lessThan(initialLevel));
    expect(tester.takeException(), isNull);
  });
}

double _firstWaveY(WidgetTester tester) {
  final clipPath = tester.widget<ClipPath>(find.byType(ClipPath).first);
  final clipper = clipPath.clipper! as WaveClipper;

  return clipper.verticalOffset;
}

double _headerOpacity(WidgetTester tester) {
  final header = find
      .ancestor(
        of: find.text('Test section'),
        matching: find.byWidgetPredicate(
          (Widget widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration! as BoxDecoration).color != null,
        ),
      )
      .first;
  final decoration = tester.widget<Container>(header).decoration! as BoxDecoration;

  return decoration.color!.a;
}

Future<void> _pumpFitnessScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(430, 932),
  double textScale = 1,
  bool disableAnimations = false,
  bool wrapWithTheme = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final mediaQuery = MediaQueryData.fromView(tester.view)
      .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: disableAnimations);

  await tester.pumpWidget(
    LocalizedTestApp(
      theme: FitnessAppTheme.build(),
      home: MediaQuery(
        data: mediaQuery,
        child: wrapWithTheme ? Scaffold(body: screen) : screen,
      ),
    ),
  );
  await tester.pump();
}

double _contrastRatio(Color foreground, Color background) {
  final lighter = math.max(foreground.computeLuminance(), background.computeLuminance());
  final darker = math.min(foreground.computeLuminance(), background.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

void _evictAssets(Iterable<String> assets) {
  for (final asset in assets) {
    rootBundle.evict(asset);
  }
}
