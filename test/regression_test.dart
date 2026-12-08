import 'dart:ui' show Tristate;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:templates/app/app_drawer.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/app/app_shell.dart';
import 'package:templates/features/support/about_screen.dart';
import 'package:templates/features/support/feedback_screen.dart';
import 'package:templates/features/support/help_screen.dart';
import 'package:templates/features/support/invite_friend_screen.dart';
import 'package:templates/features/gallery/home_screen.dart';
import 'package:templates/features/templates/dating_app/dating_home_screen.dart';
import 'package:templates/features/templates/design_course/course_info_screen.dart';
import 'package:templates/features/templates/design_course/home_design_course.dart';
import 'package:templates/features/templates/design_course/models/category.dart';
import 'package:templates/features/templates/design_course/models/saved_courses.dart';
import 'package:templates/features/templates/finance_app/finance_home_screen.dart';
import 'package:templates/features/templates/fitness_app/bottom_navigation_view/bottom_bar_view.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_home_screen.dart';
import 'package:templates/features/templates/fitness_app/training/training_screen.dart';
import 'package:templates/features/templates/fitness_app/ui_view/area_list_view.dart';
import 'package:templates/features/templates/fitness_app/ui_view/fitness_section_scaffold.dart';
import 'package:templates/features/templates/fitness_app/ui_view/glass_view.dart';
import 'package:templates/features/templates/fitness_app/ui_view/workout_view.dart';
import 'package:templates/features/templates/hotel_booking/calendar_popup_view.dart';
import 'package:templates/features/templates/hotel_booking/custom_calendar.dart';
import 'package:templates/features/templates/hotel_booking/filters_screen.dart';
import 'package:templates/features/templates/hotel_booking/hotel_home_screen.dart';
import 'package:templates/features/templates/hotel_booking/hotel_list_view.dart';
import 'package:templates/features/templates/hotel_booking/model/hotel_list_data.dart';
import 'package:templates/features/templates/hotel_booking/range_slider_view.dart';
import 'package:templates/features/templates/hotel_booking/slider_view.dart';
import 'package:templates/features/templates/hotel_booking/smooth_star_rating.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart' as app;

import 'localized_test_app.dart';

void main() {
  testWidgets('root app uses the adaptive shell', (WidgetTester tester) async {
    await tester.runAsync(app.main);
    await tester.pump();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('local template content is present on the first rendered frame', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
      'assets/fitness_app/eaten.png',
      'assets/fitness_app/burned.png',
      'assets/fitness_app/breakfast.png',
      'assets/fitness_app/tab_1.png',
      'assets/fitness_app/tab_1s.png',
      'assets/fitness_app/tab_2.png',
      'assets/fitness_app/tab_2s.png',
      'assets/fitness_app/tab_3.png',
      'assets/fitness_app/tab_3s.png',
      'assets/fitness_app/tab_4.png',
      'assets/fitness_app/tab_4s.png',
    ]);
    await _pumpScreen(tester, const DesignCourseHomeScreen());

    expect(find.text(english.userInterfaceDesign), findsOneWidget);
    expect(find.text(english.appDesignCourse), findsWidgets);

    await _pumpScreen(tester, const FitnessAppHomeScreen());

    expect(find.text(english.myDiary), findsOneWidget);
    expect(find.text(english.mediterraneanDiet), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.pump();

    expect(find.text(english.training), findsWidgets);
    expect(find.text(english.yourProgram), findsOneWidget);

    await _pumpScreen(tester, const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('iOS status-bar tap scrolls every template home screen to the top', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 600);
    addTearDown(tester.view.reset);

    await _expectStatusBarTapScrollsToTop(tester, const HotelHomeScreen());
    await _expectStatusBarTapScrollsToTop(tester, const FitnessAppHomeScreen());
    await _expectStatusBarTapScrollsToTop(tester, const DesignCourseHomeScreen());
    await _expectStatusBarTapScrollsToTop(tester, const FinanceHomeScreen());
    await _expectStatusBarTapScrollsToTop(tester, const DatingHomeScreen());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('course details and staged actions render without layout errors', (WidgetTester tester) async {
    _evictAssets(<String>['assets/design_course/interFace4.png']);
    await _pumpScreen(
      tester,
      CourseInfoScreen(course: Category.popularCourseList(english)[1], savedCourses: SavedCourses()),
    );

    expect(find.text(english.webDesignCourse), findsOneWidget);
    expect(find.text(english.previewOnlyEnrollmentIsNotAvailable), findsOneWidget);
    expect(find.text('Join Course'), findsNothing);

    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('28'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('4.9'), findsOneWidget);
    expect(find.text(english.sample2Hours), findsOneWidget);
    expect(find.byTooltip(english.back).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pumpScreen(tester, const SizedBox());
  });

  testWidgets('course details keep primary content visible on phone viewports', (WidgetTester tester) async {
    final course = Category.categoryList(english).first;
    _evictAssets(<String>[course.imagePath]);
    await _pumpScreen(
      tester,
      CourseInfoScreen(course: course, savedCourses: SavedCourses()),
      size: const Size(402, 874),
      disableAnimations: true,
    );

    final panelBounds = tester.getRect(find.byType(SingleChildScrollView));
    final titleBounds = tester.getRect(find.text(course.title));
    final priceBounds = tester.getRect(find.text(english.money(course.money, 'USD', decimalDigits: 0)));
    final backButtonBounds = tester.getRect(find.byTooltip(english.back));

    expect(titleBounds.top, greaterThanOrEqualTo(panelBounds.top));
    expect(titleBounds.bottom, lessThan(panelBounds.bottom));
    expect(priceBounds.top, greaterThan(titleBounds.bottom));
    expect(priceBounds.bottom, lessThan(panelBounds.bottom));
    expect(backButtonBounds.shortestSide, greaterThanOrEqualTo(kMinInteractiveDimension));
  });

  testWidgets('course details follow updated course and saved-state inputs', (WidgetTester tester) async {
    final firstCourse = Category.popularCourseList(english).first;
    final secondCourse = Category.popularCourseList(english).last;
    final firstSavedCourses = SavedCourses()..toggle(firstCourse);
    final secondSavedCourses = SavedCourses();
    var course = firstCourse;
    var savedCourses = firstSavedCourses;
    late StateSetter updateCourse;
    _evictAssets(<String>[firstCourse.imagePath, secondCourse.imagePath]);

    await _pumpScreen(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          updateCourse = setState;
          return CourseInfoScreen(course: course, savedCourses: savedCourses);
        },
      ),
      disableAnimations: true,
    );

    expect(find.text(firstCourse.title), findsOneWidget);
    expect(find.bySemanticsLabel(english.removeSavedSampleCourse), findsOneWidget);

    updateCourse(() {
      course = secondCourse;
      savedCourses = secondSavedCourses;
    });
    await tester.pump();

    expect(find.text(secondCourse.title), findsOneWidget);
    expect(find.bySemanticsLabel(english.saveSampleCourse), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(english.saveSampleCourse));
    await tester.pump();

    expect(secondSavedCourses.contains(secondCourse), isTrue);
    expect(firstSavedCourses.contains(secondCourse), isFalse);
  });

  testWidgets('course selection opens the matching sample details', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
    ]);
    await _pumpScreen(tester, const DesignCourseHomeScreen(), disableAnimations: true);
    final webCourse = Category.popularCourseList(english)
        .singleWhere((Category course) => course.title == english.webDesignCourse);

    await tester.tap(find.bySemanticsLabel(webCourse.accessibilityLabel(english)).first);
    await tester.pumpAndSettle();

    expect(find.byType(CourseInfoScreen), findsOneWidget);
    expect(find.text(english.webDesignCourse), findsOneWidget);
    expect(find.text(english.money(webCourse.money, 'USD', decimalDigits: 0)), findsOneWidget);
    expect(find.text('4.9'), findsOneWidget);
    expect(find.text('28'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('featured course selection opens the exact tapped sample', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
    ]);
    await _pumpScreen(tester, const DesignCourseHomeScreen(), disableAnimations: true);

    final researchCourse = Category.categoryList(english)
        .singleWhere((Category course) => course.title == english.userExperienceResearch);
    final secondFeaturedCourse = find.bySemanticsLabel(researchCourse.accessibilityLabel(english));
    await tester.ensureVisible(secondFeaturedCourse);
    await tester.pump();
    await tester.tap(secondFeaturedCourse);
    await tester.pumpAndSettle();

    expect(find.byType(CourseInfoScreen), findsOneWidget);
    expect(find.text(english.userExperienceResearch), findsOneWidget);
    expect(find.text(english.money(researchCourse.money, 'USD', decimalDigits: 0)), findsOneWidget);
    expect(find.text('4.6'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('water reminder card follows its supplied animation', (WidgetTester tester) async {
    _evictAssets(<String>['assets/fitness_app/glass.png']);
    final controller = AnimationController(duration: const Duration(milliseconds: 100), vsync: tester);
    addTearDown(controller.dispose);

    await _pumpScreen(tester, GlassView(animation: controller));
    controller.value = 1;
    await tester.pump();

    expect(find.text(english.prepareYourStomachForLunchWithOneOrTwoGlasses), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar updates and applies a newly selected end date', (WidgetTester tester) async {
    final now = DateTime.now();
    final initialStart = DateTime(now.year, now.month, 5);
    final initialEnd = DateTime(now.year, now.month, 10);
    final selectedEnd = DateTime(now.year, now.month, 20);
    DateTime? appliedStart;
    DateTime? appliedEnd;

    await _pumpScreen(
      tester,
      CalendarPopupView(
        initialStartDate: initialStart,
        initialEndDate: initialEnd,
        onApplyClick: (DateTime start, DateTime end) {
          appliedStart = start;
          appliedEnd = end;
        },
      ),
    );

    await tester.tap(find.text('${selectedEnd.day}'));
    await tester.pump();

    expect(find.text(DateFormat.MMMEd('en').format(selectedEnd)), findsOneWidget);

    await tester.tap(find.text(english.apply));
    await tester.pumpAndSettle();

    expect(appliedStart, initialStart);
    expect(appliedEnd, selectedEnd);
    expect(tester.takeException(), isNull);
  });

  testWidgets('calendar distinguishes matching days from different years', (WidgetTester tester) async {
    final now = DateTime.now();
    final previousStart = DateTime(now.year - 1, now.month, 5);
    final previousEnd = DateTime(now.year - 1, now.month, 10);
    DateTime? selectedStart;
    DateTime? selectedEnd;

    await _pumpScreen(
      tester,
      CustomCalendarView(
        initialStartDate: previousStart,
        initialEndDate: previousEnd,
        startEndDateChange: (DateTime start, DateTime end) {
          selectedStart = start;
          selectedEnd = end;
        },
      ),
    );

    for (var month = 0; month < 12; month += 1) {
      await tester.tap(find.byTooltip(english.nextMonth));
      await tester.pump();
    }
    final matchingCurrentDate = find.bySemanticsLabel(
      DateFormat.yMMMMEEEEd('en').format(DateTime(now.year, now.month, 5)),
    );
    await tester.tap(matchingCurrentDate);
    await tester.pump();

    expect(selectedStart, previousStart);
    expect(selectedEnd, DateTime(now.year, now.month, 5));
  });

  testWidgets('calendar compares selected days independently of their time', (WidgetTester tester) async {
    final now = DateTime.now();
    final initialStart = DateTime(now.year, now.month, 5, 9);
    final initialEnd = DateTime(now.year, now.month, 10, 18);
    var completedRanges = 0;

    await _pumpScreen(
      tester,
      CustomCalendarView(
        initialStartDate: initialStart,
        initialEndDate: initialEnd,
        startEndDateChange: (_, _) => completedRanges += 1,
      ),
    );

    await tester.tap(find.text('${initialStart.day}').first);
    await tester.pump();
    await tester.tap(find.text('${initialEnd.day}').first);
    await tester.pump();

    expect(completedRanges, 0);
  });

  testWidgets('filter edits do not mutate the defaults of a fresh screen', (WidgetTester tester) async {
    await _pumpScreen(tester, const FiltersScreen());

    Finder freeBreakfastControl() => find.widgetWithText(CheckboxListTile, english.freeBreakfast);

    expect(tester.widget<CheckboxListTile>(freeBreakfastControl()).value, isFalse);
    await tester.tap(find.text(english.freeBreakfast));
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(freeBreakfastControl()).value, isTrue);

    await _pumpScreen(tester, const FiltersScreen(key: ValueKey<String>('fresh-filters')));

    expect(tester.widget<CheckboxListTile>(freeBreakfastControl()).value, isFalse);
  });

  testWidgets('drawer shows the sample profile without fake account actions', (WidgetTester tester) async {
    await _pumpScreen(tester, const AppShell());

    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();

    final avatar = find.descendant(
      of: find.byType(AppDrawer),
      matching: find.byWidgetPredicate(
        (Widget widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/images/userImage.png',
      ),
    );
    expect(avatar, findsOneWidget);
    expect(find.descendant(of: find.byType(AppDrawer), matching: find.text('Shaquille Oatmeal')), findsOneWidget);
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);
    expect(find.text('Sign Out'), findsNothing);

    await tester.tap(find.text(english.feedback));
    await tester.pumpAndSettle();
    expect(find.text(english.feedbackTitle), findsOneWidget);
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);

    await _pumpScreen(tester, const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('drawer opens every app section', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/helpImage.png', 'assets/images/inviteImage.png']);
    await _pumpScreen(tester, const AppShell());

    for (final (String destination, String content) in <(String, String)>[
      (english.help, english.helpTitle),
      (english.inviteFriends, english.inviteTitle),
      (english.about, english.openSource),
    ]) {
      await tester.tap(find.byTooltip(english.openNavigationMenu));
      await tester.pumpAndSettle();
      await tester.tap(find.text(destination));
      await tester.pumpAndSettle();
      expect(find.text(content), findsOneWidget);
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('home templates and layout control expose accessible labels', (WidgetTester tester) async {
    await _pumpScreen(tester, const AppShell());

    expect(find.bySemanticsLabel(english.hotelBooking), findsOneWidget);
    expect(find.bySemanticsLabel(english.fitnessApp), findsOneWidget);
    expect(find.bySemanticsLabel(english.designCourse), findsOneWidget);
    expect(find.byTooltip(english.showOneColumn), findsOneWidget);
    final homeTitle = find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name));
    final initialTitleBounds = tester.getRect(homeTitle);
    expect(initialTitleBounds.top, greaterThanOrEqualTo(0));

    await tester.tap(find.byTooltip(english.showOneColumn));
    await tester.pump();

    expect(find.byTooltip(english.showMultipleColumns), findsOneWidget);
    expect(tester.getRect(homeTitle), initialTitleBounds);

    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.help));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.home));
    await tester.pumpAndSettle();

    expect(find.byTooltip(english.showMultipleColumns), findsOneWidget);
    expect(
      (tester.widget<GridView>(find.byType(GridView)).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      1,
    );
  });

  testWidgets('every gallery card opens its declared template at the original text scale', (WidgetTester tester) async {
    await _pumpScreen(tester, _gallery(), textScale: 2, disableAnimations: true);

    for (final scenario in <({Type destination, String title})>[
      (title: english.hotelBooking, destination: HotelHomeScreen),
      (title: english.fitnessApp, destination: FitnessAppHomeScreen),
      (title: english.designCourse, destination: DesignCourseHomeScreen),
      (title: english.personalFinance, destination: FinanceHomeScreen),
      (title: english.datingAndSocial, destination: DatingHomeScreen),
    ]) {
      final card = find.bySemanticsLabel(scenario.title);
      await tester.ensureVisible(card);
      await tester.pump();
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(scenario.destination), findsOneWidget, reason: scenario.title);
      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(scenario.destination))).scale(1),
        1,
        reason: scenario.title,
      );
      Navigator.of(tester.element(find.byType(scenario.destination))).pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    expect(tester.takeException(), isNull);
  });

  testWidgets('template detail routes keep the original text scale', (WidgetTester tester) async {
    await _pumpScreen(tester, _gallery(), textScale: 2, disableAnimations: true);

    await tester.tap(find.bySemanticsLabel(english.designCourse));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(Category.categoryList(english).first.accessibilityLabel(english)).first);
    await tester.pumpAndSettle();

    expect(MediaQuery.textScalerOf(tester.element(find.byType(CourseInfoScreen))).scale(1), 1);

    Navigator.of(tester.element(find.byType(CourseInfoScreen))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(DesignCourseHomeScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(english.hotelBooking));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.filter));
    await tester.pumpAndSettle();

    expect(MediaQuery.textScalerOf(tester.element(find.byType(FiltersScreen))).scale(1), 1);

    Navigator.of(tester.element(find.byType(FiltersScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.chooseDate));
    await tester.pumpAndSettle();

    expect(MediaQuery.textScalerOf(tester.element(find.byType(CalendarPopupView))).scale(1), 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home template grid shows more columns on tablet widths', (WidgetTester tester) async {
    int columns() =>
        (tester.widget<GridView>(find.byType(GridView)).gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount;

    await _pumpScreen(tester, _gallery(), disableAnimations: true);
    final phoneColumns = columns();
    expect(phoneColumns, greaterThan(1));

    await _pumpScreen(tester, _gallery(), size: const Size(1024, 1366), disableAnimations: true);

    expect(columns(), greaterThan(phoneColumns));
  });

  testWidgets('featured course artwork never covers its title', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
    ]);
    await _pumpScreen(tester, const DesignCourseHomeScreen(), size: const Size(402, 874), disableAnimations: true);

    final firstCourseImage = find
        .byWidgetPredicate(
          (Widget widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == 'assets/design_course/interFace1.png',
        )
        .first;
    final imageBounds = tester.getRect(firstCourseImage);
    final titleBounds = tester.getRect(find.text(english.userInterfaceDesign).first);
    final featuredCardBounds = tester.getRect(
      find.bySemanticsLabel(Category.categoryList(english).first.accessibilityLabel(english)).first,
    );

    expect(imageBounds.overlaps(titleBounds), isFalse);
    expect(featuredCardBounds.contains(titleBounds.center), isTrue);
    expect(find.byIcon(Icons.add), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('popular course cards fit a narrow phone viewport', (WidgetTester tester) async {
    await _pumpScreen(tester, const DesignCourseHomeScreen(), size: const Size(320, 640), disableAnimations: true);

    expect(find.text(english.appDesignCourse), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitness templates show their diary and workout content', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/fitness_app/eaten.png',
      'assets/fitness_app/burned.png',
      'assets/fitness_app/breakfast.png',
      'assets/fitness_app/runner.png',
      'assets/fitness_app/back.png',
      'assets/fitness_app/area1.png',
      'assets/fitness_app/area2.png',
      'assets/fitness_app/area3.png',
      'assets/fitness_app/tab_1.png',
      'assets/fitness_app/tab_1s.png',
      'assets/fitness_app/tab_2.png',
      'assets/fitness_app/tab_2s.png',
      'assets/fitness_app/tab_3.png',
      'assets/fitness_app/tab_3s.png',
      'assets/fitness_app/tab_4.png',
      'assets/fitness_app/tab_4s.png',
    ]);
    await _pumpScreen(tester, const FitnessAppHomeScreen(), size: const Size(402, 874), disableAnimations: true);

    expect(find.text(english.mediterraneanDiet), findsOneWidget);
    expect(find.text(english.sample15May), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();

    final workout = find.byType(WorkoutView);
    final playIcon = find.descendant(of: workout, matching: find.byIcon(Icons.arrow_right));
    expect(playIcon, findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward), findsAtLeastNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitness section headers follow a replacement parent animation', (WidgetTester tester) async {
    final firstAnimation = AnimationController(vsync: tester);
    final secondAnimation = AnimationController(vsync: tester, value: 1);
    addTearDown(firstAnimation.dispose);
    addTearDown(secondAnimation.dispose);
    Animation<double> animation = firstAnimation;
    late StateSetter updateAnimation;

    await _pumpScreen(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          updateAnimation = setState;
          return FitnessSectionScaffold(
            title: 'Sample section',
            animation: animation,
            sections: const <Widget>[Text('Sample content')],
          );
        },
      ),
    );

    final headerFade = find.descendant(of: find.byType(FitnessSectionScaffold), matching: find.byType(FadeTransition));
    expect(tester.widget<FadeTransition>(headerFade).opacity.value, 0);
    updateAnimation(() => animation = secondAnimation);
    await tester.pump();

    expect(tester.widget<FadeTransition>(headerFade).opacity.value, 1);
  });

  testWidgets('fitness content scrolls fully clear of its navigation bar', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/fitness_app/eaten.png',
      'assets/fitness_app/burned.png',
      'assets/fitness_app/breakfast.png',
      'assets/fitness_app/glass.png',
      'assets/fitness_app/tab_1.png',
      'assets/fitness_app/tab_1s.png',
      'assets/fitness_app/tab_2.png',
      'assets/fitness_app/tab_2s.png',
      'assets/fitness_app/tab_3.png',
      'assets/fitness_app/tab_3s.png',
      'assets/fitness_app/tab_4.png',
      'assets/fitness_app/tab_4s.png',
    ]);
    await _pumpScreen(tester, const FitnessAppHomeScreen(), disableAnimations: true);

    final verticalScrollable = find
        .byWidgetPredicate((Widget widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down)
        .first;
    await tester.drag(verticalScrollable, const Offset(0, -5000));
    await tester.pumpAndSettle();

    final reminder = find.text(english.prepareYourStomachForLunchWithOneOrTwoGlasses);
    expect(reminder, findsOneWidget);
    expect(tester.getRect(reminder).bottom, lessThan(tester.getRect(find.byType(BottomBarView)).top));

    await tester.tap(find.bySemanticsLabel(english.training).first);
    await tester.pump();
    final trainingScrollable = find
        .descendant(
          of: find.byType(TrainingScreen),
          matching: find.byWidgetPredicate(
            (Widget widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
          ),
        )
        .first;
    final trainingScrollState = tester.state<ScrollableState>(trainingScrollable);
    trainingScrollState.position.jumpTo(trainingScrollState.position.maxScrollExtent);
    await tester.pump();

    expect(find.byType(AreaListView), findsOneWidget);
    expect(tester.getRect(find.byType(AreaListView)).bottom, lessThan(tester.getRect(find.byType(BottomBarView)).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('app navigation remains usable at maximum text size', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpScreen(tester, const AppShell(), size: const Size(320, 568), textScale: 3.2, disableAnimations: true);

    final galleryTitle = find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name));
    expect(galleryTitle, findsOneWidget);
    _expectFullTextHeight(tester, galleryTitle);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);
    expect(tester.takeException(), isNull);
    final drawerScrollable = find.descendant(of: find.byType(AppDrawer), matching: find.byType(Scrollable));
    await tester.dragUntilVisible(find.text(english.inviteFriends), drawerScrollable, const Offset(0, -100));
    await tester.ensureVisible(find.text(english.inviteFriends));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    expect(find.text(english.inviteFriends), findsOneWidget);
    expect(tester.getCenter(find.text(english.inviteFriends)).dy, lessThan(568));
    _expectFullTextHeight(tester, find.text(english.inviteFriends));
    final inviteLabelBounds = tester.getRect(find.text(english.inviteFriends));
    final inviteItemBounds = tester.getRect(find.bySemanticsLabel(english.inviteFriends));
    expect(inviteItemBounds.top, lessThanOrEqualTo(inviteLabelBounds.top));
    expect(inviteItemBounds.bottom, greaterThanOrEqualTo(inviteLabelBounds.bottom));
    await tester.tap(find.text(english.inviteFriends));
    await tester.pumpAndSettle();
    expect(find.text(english.inviteTitle), findsOneWidget);
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);
    expect(find.semantics.byLabel(english.navigationMenu), findsNothing);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('drawer exposes selected semantics and closes on the system back action', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpScreen(tester, const AppShell(), disableAnimations: true);

    expect(find.bySemanticsLabel(english.hotelBooking), findsOneWidget);
    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();

    expect(find.semantics.byLabel(english.navigationMenu), findsOneWidget);
    expect(find.semantics.byLabel(english.closeNavigationMenu), findsOneWidget);
    expect(find.semantics.byLabel(english.hotelBooking), findsNothing);
    final homeNode = tester.getSemantics(find.bySemanticsLabel(english.home));
    expect(homeNode.flagsCollection.isSelected, Tristate.isTrue);
    expect(homeNode.flagsCollection.isButton, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.semantics.byLabel(english.navigationMenu), findsNothing);
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);
    expect(find.semantics.byLabel(english.hotelBooking), findsOneWidget);
    expect(find.byType(AppShell), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('drawer animation retains the active screen instance', (WidgetTester tester) async {
    await _pumpScreen(tester, const AppShell());
    final shellAnimation = find.byWidgetPredicate(
      (Widget widget) => widget is AnimatedBuilder && widget.child is TemplateGalleryScreen,
    );
    final activeScreen = tester.widget<AnimatedBuilder>(shellAnimation).child;

    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.widget<AnimatedBuilder>(shellAnimation).child, same(activeScreen));
    expect(tester.takeException(), isNull);
  });

  testWidgets('drawer releases settle by position and deliberate fling direction', (WidgetTester tester) async {
    await _pumpScreen(tester, const AppShell());
    final dragStart = tester.getBottomLeft(find.byType(AppShell)) + const Offset(24, -100);
    final galleryTitle = find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name));
    final closedTitleLeft = tester.getTopLeft(galleryTitle).dx;

    await tester.timedDragFrom(dragStart, const Offset(80, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);

    await tester.timedDragFrom(dragStart, const Offset(200, 0), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);

    await tester.tap(find.byTooltip(english.closeNavigationMenu));
    await tester.pumpAndSettle();
    await tester.flingFrom(dragStart, const Offset(60, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);

    final openDragStart = Offset(tester.getTopLeft(find.byType(TemplateGalleryScreen)).dx + 40, dragStart.dy);
    await tester.flingFrom(openDragStart, const Offset(-60, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);
    expect(tester.getTopLeft(galleryTitle).dx, closeTo(closedTitleLeft, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion opens and closes the drawer at its final positions', (WidgetTester tester) async {
    await _pumpScreen(tester, const AppShell(), disableAnimations: true);
    final galleryTitle = find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name));
    final closedTitleLeft = tester.getTopLeft(galleryTitle).dx;

    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pump();

    final openTitleLeft = tester.getTopLeft(galleryTitle).dx;
    expect(openTitleLeft, greaterThan(closedTitleLeft));
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(galleryTitle).dx, openTitleLeft);

    await tester.tap(find.byTooltip(english.closeNavigationMenu));
    await tester.pump();

    expect(tester.getTopLeft(galleryTitle).dx, closeTo(closedTitleLeft, 0.01));
    expect(find.byTooltip(english.openNavigationMenu), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('enabling reduced motion mid-transition snaps the drawer to its nearest endpoint', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);
    var reduceMotion = false;
    late StateSetter updateMediaQuery;
    await tester.pumpWidget(
      LocalizedTestApp(
        home: StatefulBuilder(
          builder: (BuildContext context, StateSetter setState) {
            updateMediaQuery = setState;
            final data = MediaQueryData.fromView(tester.view).copyWith(disableAnimations: reduceMotion);
            return MediaQuery(
              data: data,
              child: const Scaffold(body: AppShell()),
            );
          },
        ),
      ),
    );

    final galleryTitle = find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name));
    final closedTitleLeft = tester.getTopLeft(galleryTitle).dx;
    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final midTitleLeft = tester.getTopLeft(galleryTitle).dx;
    expect(midTitleLeft, greaterThan(closedTitleLeft));

    updateMediaQuery(() => reduceMotion = true);
    await tester.pump();

    final snappedTitleLeft = tester.getTopLeft(galleryTitle).dx;
    expect(snappedTitleLeft, greaterThan(midTitleLeft));
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getTopLeft(galleryTitle).dx, snappedTitleLeft);
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('app shell handles landscape safe areas', (WidgetTester tester) async {
    await _pumpScreen(
      tester,
      const AppShell(),
      size: const Size(932, 430),
      textScale: 2,
      disableAnimations: true,
      padding: const EdgeInsets.symmetric(horizontal: 44),
    );

    expect(
      find.descendant(of: find.byType(TemplateGalleryScreen), matching: find.text(AppIdentity.name)),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(english.openNavigationMenu));
    await tester.pumpAndSettle();
    expect(find.byTooltip(english.closeNavigationMenu), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('course details keep their content panel inside landscape viewports', (WidgetTester tester) async {
    _evictAssets(<String>['assets/design_course/interFace4.png']);
    await _pumpScreen(
      tester,
      CourseInfoScreen(course: Category.popularCourseList(english)[1], savedCourses: SavedCourses()),
      size: const Size(932, 430),
      disableAnimations: true,
      padding: const EdgeInsets.only(left: 44, right: 36),
    );

    expect(find.text(english.webDesignCourse), findsOneWidget);
    expect(tester.getTopLeft(find.text(english.webDesignCourse)).dy, lessThan(430));
    expect(find.byTooltip(english.back), findsOneWidget);
    expect(tester.getRect(find.byTooltip(english.back)).left, greaterThanOrEqualTo(44));
    expect(tester.getRect(find.bySemanticsLabel(english.saveSampleCourse)).right, lessThanOrEqualTo(932 - 36));
    expect(tester.takeException(), isNull);
  });

  testWidgets('ratings are read-only unless a callback is supplied', (WidgetTester tester) async {
    var rating = 0.0;
    await _pumpScreen(
      tester,
      Column(
        children: <Widget>[
          const SmoothStarRating(rating: 4.5),
          SmoothStarRating(onRatingChanged: (double value) => rating = value),
        ],
      ),
    );

    expect(find.byType(GestureDetector), findsOneWidget);
    await tester.tapAt(tester.getTopLeft(find.byType(SmoothStarRating).last) + const Offset(70, 12));

    expect(rating, 3);

    await tester.dragFrom(
      tester.getTopLeft(find.byType(SmoothStarRating).last) + const Offset(12, 12),
      const Offset(100, 0),
    );

    expect(rating, 4.5);
  });

  testWidgets('hotel details show their location and distance on phone and tablet', (WidgetTester tester) async {
    _evictAssets(<String>['assets/hotel/hotel_1.png']);
    final controller = AnimationController(vsync: tester, value: 1);
    addTearDown(controller.dispose);
    final hotel = HotelListData.samples(english).first;
    final hotelCard = HotelListView(
      hotelData: hotel,
      isFavorite: false,
      onFavoriteChanged: () {},
      animation: controller,
    );

    await _pumpScreen(tester, hotelCard);

    final location = find.text(english.wembleyLondon);
    final distance = find.text(english.valueKmToCity(english.number(hotel.distanceKm, decimalDigits: 1)));
    expect(location, findsOneWidget);
    expect(distance, findsOneWidget);
    expect(tester.takeException(), isNull);

    await _pumpScreen(tester, hotelCard, size: const Size(1024, 1366));

    expect(location, findsOneWidget);
    expect(distance, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hotel controls update through their rendered callbacks and dispose cleanly', (
    WidgetTester tester,
  ) async {
    RangeValues? rangeValues;
    double? distance;

    await _pumpScreen(
      tester,
      Column(
        children: <Widget>[
          RangeSliderView(
            values: const RangeValues(100, 600),
            onChangeRangeValues: (RangeValues values) => rangeValues = values,
          ),
          SliderView(distanceValue: 50, onDistanceChanged: (double value) => distance = value),
        ],
      ),
    );

    tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(const RangeValues(200, 700));
    tester.widget<Slider>(find.byType(Slider)).onChanged!(75);
    await tester.pump();

    expect(rangeValues, const RangeValues(200, 700));
    expect(distance, 75);

    await _pumpScreen(
      tester,
      Directionality(
        textDirection: TextDirection.rtl,
        child: RangeSliderView(values: const RangeValues(100, 600), onChangeRangeValues: (_) {}),
      ),
    );
    expect(tester.takeException(), isNull);

    await _pumpScreen(tester, const HotelHomeScreen());
    await tester.tap(find.text(english.chooseDate));
    await tester.pump();
    expect(find.byType(CalendarPopupView), findsOneWidget);
    Navigator.of(tester.element(find.byType(CalendarPopupView))).pop();
    await tester.pump();

    expect(find.text(english.sampleGuests), findsOneWidget);
    expect(find.text(english.sample1Room2Adults), findsOneWidget);
    await tester.tap(find.text(english.sampleGuests));
    await tester.pump();
    expect(find.byType(CalendarPopupView), findsNothing);
    await _pumpScreen(tester, const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('hotel sliders resynchronize when their parent supplies new values', (WidgetTester tester) async {
    var range = const RangeValues(100, 600);
    var distance = 50.0;
    late StateSetter updateControls;

    await _pumpScreen(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          updateControls = setState;
          return Column(
            children: <Widget>[
              RangeSliderView(values: range, onChangeRangeValues: (_) {}),
              SliderView(distanceValue: distance, onDistanceChanged: (_) {}),
            ],
          );
        },
      ),
    );

    tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(const RangeValues(200, 700));
    await tester.pump();
    updateControls(() {});
    await tester.pump();

    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values, const RangeValues(200, 700));

    updateControls(() {
      range = const RangeValues(250, 800);
      distance = 70;
    });
    await tester.pump();

    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values, range);
    expect(tester.widget<Slider>(find.byType(Slider)).value, distance);
  });

  testWidgets('hotel date selection updates the visible stay summary', (WidgetTester tester) async {
    final now = DateTime.now();
    final replacementEnd = DateTime(now.year, now.month + 1, 20);
    _evictAssets(HotelListData.samples(english).map((HotelListData hotel) => hotel.imagePath));
    await _pumpScreen(tester, const HotelHomeScreen(), disableAnimations: true);

    await tester.tap(find.text(english.chooseDate));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(english.nextMonth));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(DateFormat.yMMMMEEEEd('en').format(replacementEnd)));
    await tester.pump();
    await tester.tap(find.text(english.apply));
    await tester.pumpAndSettle();

    expect(find.textContaining(DateFormat.MMMd('en').format(replacementEnd)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('support and sharing screens remain usable in a compact accessible viewport', (
    WidgetTester tester,
  ) async {
    _evictAssets(<String>[
      'assets/images/feedbackImage.png',
      'assets/images/helpImage.png',
      'assets/images/inviteImage.png',
    ]);
    final scenarios = <({Widget screen, Finder Function() action})>[
      (
        screen: HelpScreen(launcher: (_) async => false),
        action: () => find.widgetWithText(FilledButton, english.emailUs),
      ),
      (
        screen: FeedbackScreen(launcher: (_) async => false),
        action: () => find.widgetWithText(FilledButton, english.send),
      ),
      (
        screen: InviteFriendScreen(sharer: (_, _) async {}),
        action: () => find.widgetWithText(FilledButton, english.share),
      ),
      (screen: const AboutScreen(), action: () => find.widgetWithText(TextButton, english.developerPortfolio)),
    ];

    for (final scenario in scenarios) {
      await _pumpScreen(tester, scenario.screen, size: const Size(320, 568), textScale: 3.2);
      final action = scenario.action();
      expect(action, findsOneWidget);

      await tester.ensureVisible(action);
      await tester.pump();

      expect(action.hitTestable(), findsOneWidget);
      expect(tester.getRect(action).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    }
  });
}

Widget _gallery() => TemplateGalleryScreen(appearance: AppAppearance.light, onAppearanceChanged: (_) {});

void _expectFullTextHeight(WidgetTester tester, Finder finder) {
  final RenderBox textBox = tester.renderObject<RenderBox>(finder);
  final fullHeight = textBox.getMaxIntrinsicHeight(textBox.size.width);
  expect(textBox.size.height, greaterThanOrEqualTo(fullHeight - 0.01));
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(430, 932),
  double textScale = 1,
  bool disableAnimations = false,
  EdgeInsets padding = EdgeInsets.zero,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final mediaQuery = MediaQueryData.fromView(tester.view).copyWith(
    textScaler: TextScaler.linear(textScale),
    disableAnimations: disableAnimations,
    padding: padding,
    viewPadding: padding,
  );

  await tester.pumpWidget(
    LocalizedTestApp(
      home: MediaQuery(
        data: mediaQuery,
        child: Scaffold(body: screen),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _expectStatusBarTapScrollsToTop(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    LocalizedTestApp(
      home: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(disableAnimations: true, padding: const EdgeInsets.only(top: 25)),
        child: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();

  final scaffold = find.descendant(of: find.byType(screen.runtimeType), matching: find.byType(Scaffold));
  expect(scaffold, findsOneWidget);

  final controller = PrimaryScrollController.of(tester.element(scaffold));
  expect(controller.hasClients, isTrue, reason: '${screen.runtimeType} must use the primary scroll controller');
  controller.jumpTo(controller.position.maxScrollExtent);
  await tester.pump();
  expect(controller.offset, greaterThan(0), reason: '${screen.runtimeType} must overflow the test viewport');

  tester.simulateStatusBarTap();
  await tester.pumpAndSettle();

  expect(controller.offset, 0);
}

void _evictAssets(Iterable<String> assets) {
  for (final asset in assets) {
    rootBundle.evict(asset);
  }
}
