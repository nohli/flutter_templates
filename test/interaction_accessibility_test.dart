import 'dart:ui' show CheckedState, SemanticsAction, Tristate;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:intl/intl.dart';
import 'package:templates/features/templates/design_course/home_design_course.dart';
import 'package:templates/features/templates/design_course/models/category.dart';
import 'package:templates/features/templates/fitness_app/bottom_navigation_view/bottom_bar_view.dart';
import 'package:templates/features/templates/fitness_app/fitness_app_home_screen.dart';
import 'package:templates/features/templates/fitness_app/ui_view/area_list_view.dart';
import 'package:templates/features/templates/hotel_booking/custom_calendar.dart';
import 'package:templates/features/templates/hotel_booking/hotel_home_screen.dart';
import 'package:templates/features/templates/hotel_booking/model/hotel_list_data.dart';
import 'package:templates/features/templates/hotel_booking/smooth_star_rating.dart';
import 'package:templates/features/gallery/home_screen.dart';
import 'package:templates/l10n/localizations.dart';

import 'localized_test_app.dart';

void main() {
  test('course lesson labels pass each course count to the plural message', () {
    const singleLesson = Category(
      id: 'single-lesson',
      title: 'Single Lesson',
      imagePath: '',
      lessonCount: 1,
      money: 0,
      rating: 0,
    );

    final firstCourse = Category.categoryList(english).first;
    expect(singleLesson.lessonLabel(english), english.lessonCount(1));
    expect(firstCourse.lessonLabel(english), english.lessonCount(firstCourse.lessonCount));
  });

  test('hotel samples use stable unique identities', () {
    final hotels = HotelListData.samples(english);
    final ids = hotels.map((HotelListData hotel) => hotel.id).toSet();

    expect(ids, hasLength(hotels.length));
    expect(ids, everyElement(isNotEmpty));
    expect(hotels, everyElement(predicate<HotelListData>((HotelListData hotel) => hotel.id != hotel.imagePath)));
  });

  testWidgets('design course category choices and search remain accessible and truthful', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
    ]);
    await _pumpScreen(tester, const DesignCourseHomeScreen());
    await tester.pump(const Duration(seconds: 2));

    final uiCategory = find.bySemanticsLabel(english.selectValueCategory(english.uiUx));
    final codingCategory = find.bySemanticsLabel(english.selectValueCategory(english.coding));
    final basicCategory = find.bySemanticsLabel(english.selectValueCategory(english.basicUi));
    for (final categoryControl in <Finder>[uiCategory, codingCategory, basicCategory]) {
      expect(tester.getRect(categoryControl).height, greaterThanOrEqualTo(48));
    }
    expect(tester.getSemantics(uiCategory).flagsCollection.isSelected, Tristate.isTrue);

    await tester.tap(codingCategory);
    await tester.pump();

    expect(tester.getSemantics(codingCategory).flagsCollection.isSelected, Tristate.isTrue);
    expect(find.text(english.userInterfaceDesign), findsNothing);
    expect(find.text(english.noSampleCoursesAreIncludedInThisCategory), findsOneWidget);
    expect(find.text(english.appDesignCourse), findsOneWidget);
    expect(find.text(english.webDesignCourse), findsOneWidget);
    expect(find.text(english.responsiveLayouts), findsOneWidget);
    expect(find.text(english.interactionDesign), findsOneWidget);

    await tester.tap(basicCategory);
    await tester.pump();

    expect(tester.getSemantics(basicCategory).flagsCollection.isSelected, Tristate.isTrue);
    expect(find.text(english.userInterfaceDesign), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'web');
    await tester.pump();

    expect(find.text(english.webDesignCourse), findsOneWidget);
    expect(find.text(english.appDesignCourse), findsNothing);
    expect(find.text(english.userInterfaceDesign), findsNothing);
    expect(find.text(english.noSampleCoursesMatchYourSearch), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'missing');
    await tester.pump();

    expect(find.text(english.noSampleCoursesMatchYourSearch), findsNWidgets(2));
    semantics.dispose();
  });

  testWidgets('gallery preserves saved courses when the template is reopened', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    _evictAssets(<String>[
      'assets/design_course/interFace1.png',
      'assets/design_course/interFace2.png',
      'assets/design_course/interFace3.png',
      'assets/design_course/interFace4.png',
      'assets/design_course/userImage.png',
    ]);
    await _pumpScreen(tester, _gallery());
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.bySemanticsLabel(english.designCourse));
    await tester.pumpAndSettle();

    final webCourse = Category.popularCourseList(english)
        .singleWhere((course) => course.title == english.webDesignCourse);
    final courseCard = find.bySemanticsLabel(webCourse.accessibilityLabel(english));
    await tester.tap(courseCard.first);
    await tester.pumpAndSettle();

    expect(find.text(english.previewOnlyEnrollmentIsNotAvailable), findsOneWidget);
    expect(find.text('Join Course'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);

    final saveCourse = find.bySemanticsLabel(english.saveSampleCourse);
    expect(tester.getRect(saveCourse).shortestSide, greaterThanOrEqualTo(48));
    expect(tester.getSemantics(saveCourse).flagsCollection.isToggled, Tristate.isFalse);

    await tester.tap(saveCourse);
    await tester.pump();

    final removeCourse = find.bySemanticsLabel(english.removeSavedSampleCourse);
    expect(removeCourse, findsOneWidget);
    expect(tester.getSemantics(removeCourse).flagsCollection.isToggled, Tristate.isTrue);
    expect(find.descendant(of: removeCourse, matching: find.byIcon(Icons.favorite_rounded)), findsOneWidget);

    await tester.tap(find.byTooltip(english.back));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(DesignCourseHomeScreen))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(english.designCourse));
    await tester.pumpAndSettle();
    await tester.tap(courseCard.first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(english.removeSavedSampleCourse), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(english.removeSavedSampleCourse));
    await tester.pump();

    await tester.tap(find.byTooltip(english.back));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(DesignCourseHomeScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(english.designCourse));
    await tester.pumpAndSettle();
    await tester.tap(courseCard.first);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(english.saveSampleCourse), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('hotel search, favorites, and applied filters update the visible local samples', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    _evictAssets(<String>[
      'assets/hotel/hotel_1.png',
      'assets/hotel/hotel_2.png',
      'assets/hotel/hotel_3.png',
      'assets/hotel/hotel_4.png',
      'assets/hotel/hotel_5.png',
    ]);
    await _pumpScreen(tester, const HotelHomeScreen());
    await tester.pump(const Duration(seconds: 1));

    await tester.enterText(find.byType(TextField), 'Queen');
    await tester.pump();

    expect(find.text(english.valueSampleHotels(2)), findsOneWidget);
    expect(find.text(english.grandRoyalHotel), findsNothing);

    final favorite = find
        .byWidgetPredicate(
          (Widget widget) =>
              widget is Semantics &&
              widget.properties.label == english.favoriteValue(english.queenHotel) &&
              widget.properties.toggled == false,
        )
        .first;
    expect(tester.getRect(favorite).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(favorite);
    await tester.pump();

    final removeFavorite = find.byWidgetPredicate(
      (Widget widget) =>
          widget is Semantics &&
          widget.properties.label == english.removeValueFromFavorites(english.queenHotel) &&
          widget.properties.toggled == true,
    );
    expect(removeFavorite, findsOneWidget);
    expect(find.descendant(of: removeFavorite, matching: find.byIcon(Icons.favorite_rounded)), findsOneWidget);
    await tester.tap(removeFavorite);
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is Semantics &&
            widget.properties.label == english.favoriteValue(english.queenHotel) &&
            widget.properties.toggled == false,
      ),
      findsNWidgets(2),
    );

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text(english.filter));
    await tester.pumpAndSettle();

    final breakfastControl = find.widgetWithText(CheckboxListTile, english.freeBreakfast);
    final homeControl = find.widgetWithText(SwitchListTile, english.home);
    expect(tester.getRect(breakfastControl).height, greaterThanOrEqualTo(48));
    expect(tester.getRect(homeControl).height, greaterThanOrEqualTo(48));
    expect(tester.getRect(find.widgetWithText(FilledButton, english.apply)).height, greaterThanOrEqualTo(48));

    await tester.tap(find.text(english.freeBreakfast));
    await tester.tap(find.text(english.home));
    await tester.tap(find.bySemanticsLabel(english.all));
    await tester.pump();

    expect(tester.getSemantics(find.bySemanticsLabel(english.all)).flagsCollection.isToggled, Tristate.isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel(english.home)).flagsCollection.isToggled, Tristate.isFalse);

    await tester.tap(find.text(english.home));
    tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(const RangeValues(1, 100));
    tester.widget<Slider>(find.byType(Slider)).onChanged!(40);
    await tester.pump();

    expect(
      tester.getSemantics(find.bySemanticsLabel(english.freeBreakfast)).flagsCollection.isChecked,
      CheckedState.isTrue,
    );
    expect(tester.getSemantics(find.bySemanticsLabel(english.home)).flagsCollection.isToggled, Tristate.isTrue);

    await tester.tap(find.text(english.apply));
    await tester.pumpAndSettle();

    expect(find.text(english.valueSampleHotels(1)), findsOneWidget);
    expect(find.text(english.grandRoyalHotel), findsOneWidget);
    expect(find.text(english.queenHotel), findsNothing);

    await tester.tap(find.text(english.filter));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel(english.freeBreakfast)).flagsCollection.isChecked,
      CheckedState.isTrue,
    );
    expect(tester.getSemantics(find.bySemanticsLabel(english.home)).flagsCollection.isToggled, Tristate.isTrue);
    expect(tester.widget<RangeSlider>(find.byType(RangeSlider)).values, const RangeValues(1, 100));
    expect(tester.widget<Slider>(find.byType(Slider)).value, 40);
    expect(find.text(english.lessThanValueKm(english.number(4, decimalDigits: 1))), findsOneWidget);
    await tester.tap(find.byTooltip(english.closeFilters));
    await tester.pumpAndSettle();
    expect(find.byType(HotelHomeScreen), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('every hotel filter independently changes the matching sample set', (WidgetTester tester) async {
    final scenarios = <({double? distanceValue, int expectedCount, String name, String? option, RangeValues? prices})>[
      (name: 'breakfast', option: english.freeBreakfast, prices: null, distanceValue: null, expectedCount: 3),
      (name: 'maximum-price', option: null, prices: const RangeValues(0, 100), distanceValue: null, expectedCount: 1),
      (name: 'distance', option: null, prices: null, distanceValue: 40, expectedCount: 4),
      (name: 'home', option: english.home, prices: null, distanceValue: null, expectedCount: 1),
      (
        name: 'minimum-price',
        option: null,
        prices: const RangeValues(190, 1000),
        distanceValue: null,
        expectedCount: 2,
      ),
    ];

    for (final scenario in scenarios) {
      await _pumpScreen(tester, HotelHomeScreen(key: ValueKey<String>(scenario.name)));
      await tester.tap(find.text(english.filter));
      await tester.pumpAndSettle();

      if (scenario.prices case final RangeValues prices) {
        tester.widget<RangeSlider>(find.byType(RangeSlider)).onChanged!(prices);
      }
      if (scenario.distanceValue case final double distanceValue) {
        tester.widget<Slider>(find.byType(Slider)).onChanged!(distanceValue);
      }
      if (scenario.option case final String option) {
        await tester.ensureVisible(find.text(option));
        await tester.tap(find.text(option));
      }
      await tester.pump();
      await tester.tap(find.text(english.apply));
      await tester.pumpAndSettle();

      expect(find.text(english.valueSampleHotels(scenario.expectedCount)), findsOneWidget, reason: scenario.name);
    }
  });

  testWidgets('calendar and ratings expose one meaningful semantic value with adequate controls', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 5);
    final end = DateTime(now.year, now.month, 10);
    var updatedRating = 3.0;
    await _pumpScreen(
      tester,
      Column(
        children: <Widget>[
          Expanded(
            child: CustomCalendarView(
              minimumDate: DateTime(now.year, now.month, 1),
              maximumDate: DateTime(now.year, now.month, 20),
              initialStartDate: start,
              initialEndDate: end,
              startEndDateChange: (_, _) {},
            ),
          ),
          const SmoothStarRating(rating: 4.5),
        ],
      ),
    );

    final previousMonth = find.byTooltip(english.previousMonth);
    final nextMonth = find.byTooltip(english.nextMonth);
    expect(tester.getRect(previousMonth).shortestSide, greaterThanOrEqualTo(48));
    expect(tester.getRect(nextMonth).shortestSide, greaterThanOrEqualTo(48));
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == english.previousMonth),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<IconButton>(
            find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == english.nextMonth),
          )
          .onPressed,
      isNull,
    );

    final selectedStart = find.bySemanticsLabel(DateFormat.yMMMMEEEEd('en').format(start));
    expect(tester.getSemantics(selectedStart).flagsCollection.isSelected, Tristate.isTrue);
    final unavailableDate = DateTime(now.year, now.month, 25);
    final unavailable = find.bySemanticsLabel(DateFormat.yMMMMEEEEd('en').format(unavailableDate));
    expect(tester.getSemantics(unavailable).flagsCollection.isEnabled, Tristate.isFalse);
    expect(tester.getSemantics(unavailable).getSemanticsData().hasAction(SemanticsAction.tap), isFalse);

    await tester.tap(find.descendant(of: selectedStart, matching: find.text('${start.day}')));
    await tester.pump();
    expect(find.text(DateFormat.yMMMM('en').format(now)), findsOneWidget);

    final rating = tester.getSemantics(find.bySemanticsLabel(english.rating).first);
    expect(rating.value, english.valueOutOfValue(english.number(4.5, decimalDigits: 1), english.number(5)));
    expect(rating.flagsCollection.isReadOnly, isTrue);
    expect(find.byIcon(Icons.star), findsNWidgets(4));
    expect(find.byIcon(Icons.star_half), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsNothing);

    late StateSetter updateRatingState;
    await _pumpScreen(
      tester,
      StatefulBuilder(
        builder: (BuildContext context, StateSetter setState) {
          updateRatingState = setState;
          return SmoothStarRating(
            rating: updatedRating,
            onRatingChanged: (double rating) {
              setState(() => updatedRating = rating);
            },
          );
        },
      ),
    );
    final interactiveRating = find.bySemanticsLabel(english.rating);
    final interactiveData = tester.getSemantics(interactiveRating).getSemanticsData();
    expect(interactiveData.hasAction(SemanticsAction.increase), isTrue);
    expect(interactiveData.hasAction(SemanticsAction.decrease), isTrue);
    tester.semantics.increase(find.semantics.byLabel(english.rating));
    await tester.pump();
    expect(updatedRating, 3.5);
    tester.semantics.decrease(find.semantics.byLabel(english.rating));
    await tester.pump();
    expect(updatedRating, 3);

    updateRatingState(() => updatedRating = 5);
    await tester.pump();
    tester.semantics.increase(find.semantics.byLabel(english.rating));
    await tester.pump();
    expect(updatedRating, 5);

    updateRatingState(() => updatedRating = 0);
    await tester.pump();
    tester.semantics.decrease(find.semantics.byLabel(english.rating));
    await tester.pump();
    expect(updatedRating, 0);
    semantics.dispose();
  });

  testWidgets('fitness navigation switches sections and reports the selected tab', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    _evictAssets(<String>[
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
    await _pumpScreen(tester, const FitnessAppHomeScreen());
    await tester.pump(const Duration(milliseconds: 650));

    final navigation = find.byType(BottomBarView);
    expect(navigation, findsOneWidget);
    expect(MediaQuery.disableAnimationsOf(tester.element(navigation)), isFalse);
    expect(TickerMode.valuesOf(tester.element(navigation)).enabled, isTrue);
    final centerIcon = find.descendant(of: navigation, matching: find.byIcon(Icons.add));
    expect(centerIcon, findsOneWidget);
    expect(find.ancestor(of: centerIcon, matching: find.byType(InkWell)), findsNothing);
    expect(find.ancestor(of: centerIcon, matching: find.byType(IconButton)), findsNothing);
    final diarySemantics = find.descendant(of: navigation, matching: find.bySemanticsLabel(english.diary)).first;
    expect(tester.getSemantics(diarySemantics).flagsCollection.isSelected, Tristate.isTrue);
    expect(find.ancestor(of: find.text(english.details), matching: find.byType(InkWell)), findsNothing);
    expect(find.text(english.sample15May), findsOneWidget);
    expect(find.bySemanticsLabel(english.sampleDay15May), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);

    final trainingButtons = find.descendant(of: navigation, matching: find.bySemanticsLabel(english.training));
    final firstTrainingControl = find.descendant(of: trainingButtons.first, matching: find.byType(InkWell));
    expect(firstTrainingControl, findsOneWidget);
    await tester.tap(firstTrainingControl);
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text(english.yourProgram), findsOneWidget);
    expect(tester.getSemantics(trainingButtons.first).flagsCollection.isSelected, Tristate.isTrue);

    final diaryButtons = find.descendant(of: navigation, matching: find.bySemanticsLabel(english.diary));
    await tester.tap(diaryButtons.at(1));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text(english.myDiary), findsOneWidget);
    expect(tester.getSemantics(diaryButtons.at(1)).flagsCollection.isSelected, Tristate.isTrue);

    await tester.tap(trainingButtons.at(1));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text(english.yourProgram), findsOneWidget);
    expect(tester.getSemantics(trainingButtons.at(1)).flagsCollection.isSelected, Tristate.isTrue);
    expect(find.byIcon(Icons.keyboard_arrow_left), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_right), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('fitness focus illustrations are descriptive rather than fake buttons', (WidgetTester tester) async {
    final controller = AnimationController(duration: const Duration(milliseconds: 100), vsync: tester);
    addTearDown(controller.dispose);
    _evictAssets(<String>[
      'assets/fitness_app/area1.png',
      'assets/fitness_app/area2.png',
      'assets/fitness_app/area3.png',
    ]);
    await _pumpScreen(tester, AreaListView(mainScreenAnimation: controller));
    controller.value = 1;
    await tester.pump(const Duration(seconds: 2));

    expect(find.bySemanticsLabel(english.sampleTrainingFocusIllustration), findsNWidgets(4));
    expect(find.byType(InkWell), findsNothing);
  });
}

Widget _gallery() => TemplateGalleryScreen(appearance: AppAppearance.light, onAppearanceChanged: (_) {});

Future<void> _pumpScreen(WidgetTester tester, Widget screen, {Size size = const Size(430, 932)}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(LocalizedTestApp(home: Scaffold(body: screen)));
  await tester.pump();
}

void _evictAssets(Iterable<String> assets) {
  for (final asset in assets) {
    rootBundle.evict(asset);
  }
}
