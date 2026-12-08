import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat, Intl;
import 'package:material_ui/material_ui.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/features/templates/channel_messenger/channel_messenger_home_screen.dart';
import 'package:templates/features/templates/dating_app/dating_inbox_screen.dart';
import 'package:templates/features/templates/design_course/home_design_course.dart';
import 'package:templates/features/templates/hotel_booking/calendar_popup_view.dart';
import 'package:templates/features/templates/hotel_booking/custom_calendar.dart';
import 'package:templates/features/templates/hotel_booking/smooth_star_rating.dart';
import 'package:templates/features/templates/private_messenger/private_messenger_home_screen.dart';
import 'package:templates/features/templates/social_feed/social_feed_home_screen.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart';

import 'generated/localization_messages.dart';
import 'localized_test_app.dart';

void main() {
  final source = _catalog('en');
  final keys = source.keys.where((key) => !key.startsWith('@')).toSet();
  final pluralKeys = keys.where((key) => _pluralMessage(source[key] as String) != null).toList();

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('${locale.toLanguageTag()} resolves every message through the app delegates', (tester) async {
      expect(GlobalMaterialLocalizations.delegate.isSupported(locale), isTrue);
      expect(GlobalCupertinoLocalizations.delegate.isSupported(locale), isTrue);
      expect(GlobalWidgetsLocalizations.delegate.isSupported(locale), isTrue);
      late AppLocalizations l10n;
      await tester.pumpWidget(
        LocalizedTestApp(
          locale: locale,
          home: Builder(
            builder: (context) {
              l10n = context.l10n;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(l10n.localeName, locale.toString());
      for (final destination in TemplateGalleryDestination.values) {
        for (final isDark in [false, true]) {
          final asset = destination.galleryPreviewPath(l10n, dark: isDark);
          expect(asset, startsWith('assets/gallery/${locale.toString()}/'));
          final bytes = await rootBundle.load(asset);
          expect(bytes.getUint32(0), 0x89504E47, reason: asset);
          expect(bytes.getUint32(16), 402, reason: asset);
          expect(bytes.getUint32(20), 874, reason: asset);
        }
      }
      expect(l10n.number(1234.5), isNotEmpty);
      expect(l10n.money(1234.5, 'USD'), isNotEmpty);
      expect(l10n.percent(0.125, decimalDigits: 1), isNotEmpty);
      expect(l10n.clock(18, 42), isNotEmpty);
      final catalog = _catalog(l10n.localeName);
      expect(catalog.keys.where((key) => !key.startsWith('@')).toSet(), keys);
      final messages = readMessages(l10n);
      expect(messages.keys.toSet(), keys);
      for (final key in keys) {
        expect(messages[key], isNotEmpty, reason: key);
        if (!source.containsKey('@$key')) {
          expect(messages[key], catalog[key], reason: key);
        }
      }
      expect(l10n.lessonCount(1), isNot(l10n.lessonCount(2)));
      expect(l10n.profilePortrait('Ari', english.online), isNot(l10n.profilePortrait('Ari', 'offline')));
      expect(l10n.chatMessageLabel('Ari', '18:42', '🍃'), contains('🍃'));
      for (final count in [0, 1, 2, 3, 5, 11, 21, 101]) {
        expect(l10n.lessonCount(count), isNotEmpty);
        expect(l10n.valueSampleHotels(count), isNotEmpty);
        expect(l10n.valueReviews(count), isNotEmpty);
        expect(l10n.valueConversationsNoPressurePickUpWhereverItFeelsNatural(count), isNotEmpty);
      }
      if (locale.languageCode == 'ar') {
        // The installed intl generic Arabic symbols use Latin digits
        expect(l10n.number(1234.5), '1,234.5');
        expect(l10n.number(2, decimalDigits: 1), '2.0');
        expect(l10n.number(4, minimumIntegerDigits: 2), '04');
      }
      for (final key in pluralKeys) {
        final template = _pluralMessage(source[key] as String)!;
        final message = catalog[key] as String;
        final plural = _pluralMessage(message);
        final categories = {for (final count in _pluralSamples) _pluralCategory(count, l10n.localeName)};
        if (plural == null) {
          expect(categories.difference({'one', 'other'}), isEmpty, reason: '$key needs plural forms');
          expect(message, contains('{${template.variable}}'), reason: key);
          continue;
        }
        expect(plural.variable, template.variable, reason: key);
        expect(plural.branches['other'], contains('{${plural.variable}}'), reason: '$key other form');
        // Languages with only one and other forms may keep one invariant form after numbers
        final needsEveryForm = categories.difference({'one', 'other'}).isNotEmpty;
        for (final count in _pluralSamples) {
          final category = _pluralCategory(count, l10n.localeName);
          if (category == 'other' || plural.branches.containsKey(category)) continue;
          if (!needsEveryForm && category == 'one') continue;
          // Generated messages treat =0, =1 and =2 as the zero, one and two forms
          final exact = const {'zero': 0, 'one': 1, 'two': 2}[category];
          final branch = exact == null ? null : plural.branches['=$exact'];
          final isCovered = branch != null && (count == exact || branch.contains('{${plural.variable}}'));
          expect(isCovered, isTrue, reason: '$key has no $category form for $count');
        }
      }
      if (locale.languageCode == 'de') {
        expect(l10n.number(1234.5), '1.234,5');
        expect(l10n.number(2, decimalDigits: 1), '2,0');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final language in ['en', 'ar']) {
    testWidgets('$language calendar range joins dates in reading order', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(375, 667);
        tester.view.devicePixelRatio = 1;
        final start = DateTime(2030, 1, 2);
        final end = DateTime(2030, 1, 4);
        await tester.pumpWidget(
          LocalizedTestApp(
            locale: Locale(language),
            home: Scaffold(
              body: CalendarPopupView(
                initialStartDate: start,
                initialEndDate: end,
                minimumDate: DateTime(2030, 1, 1),
                onApplyClick: (_, _) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(CustomCalendarView));
        final direction = Directionality.of(context);
        for (final label in [context.l10n.previousMonth, context.l10n.nextMonth]) {
          final button = find.byTooltip(label);
          final icon = find.descendant(of: button, matching: find.byType(Icon));
          final glyph = tester.renderObject<RenderParagraph>(
            find.descendant(of: icon, matching: find.byType(RichText)),
          );
          final transform = glyph.getTransformTo(tester.renderObject(button));
          expect(transform.storage[0], direction == TextDirection.rtl ? -1 : 1, reason: label);
        }
        for (var weekday = 1; weekday <= 7; weekday++) {
          final date = DateTime(2030, 1, 7).add(Duration(days: weekday - 1));
          final fullName = DateFormat.EEEE(context.l10n.localeName).format(date);
          final shortName = MaterialLocalizations.of(context).narrowWeekdays[weekday % 7];
          final header = find.descendant(of: find.bySemanticsLabel(fullName), matching: find.text(shortName));
          expect(header, findsOneWidget, reason: fullName);
          final paragraph = tester.renderObject<RenderParagraph>(header);
          final runs = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: shortName.length));
          expect(runs.map((run) => run.top).toSet(), hasLength(1), reason: fullName);
        }
        BorderRadius rangeCap(DateTime date) {
          final label = DateFormat.yMMMMEEEEd(context.l10n.localeName).format(date);
          final cell = find.ancestor(of: find.bySemanticsLabel(label), matching: find.byType(Stack)).first;
          final box = tester.widget<DecoratedBox>(find.descendant(of: cell, matching: find.byType(DecoratedBox)).first);
          return (box.decoration as BoxDecoration).borderRadius!.resolve(direction);
        }

        final startCap = rangeCap(start);
        final endCap = rangeCap(end);
        if (direction == TextDirection.rtl) {
          expect(startCap.topRight.x, greaterThan(0));
          expect(startCap.topLeft, Radius.zero);
          expect(endCap.topLeft.x, greaterThan(0));
          expect(endCap.topRight, Radius.zero);
        } else {
          expect(startCap.topLeft.x, greaterThan(0));
          expect(startCap.topRight, Radius.zero);
          expect(endCap.topRight.x, greaterThan(0));
          expect(endCap.topLeft, Radius.zero);
        }
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    });
  }

  for (final (preferred, expected) in [
    for (final locale in AppLocalizations.supportedLocales) (locale, locale.toString()),
    (const Locale('zh', 'CN'), 'zh_Hans_CN'),
    (const Locale('zh', 'TW'), 'zh_Hant_TW'),
    (const Locale('zh', 'HK'), 'zh_Hant_HK'),
  ]) {
    testWidgets('device language ${preferred.toLanguageTag()} selects $expected', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.platformDispatcher.localesTestValue = [preferred, const Locale('en')];
        await tester.pumpWidget(const UiTemplatesApp());
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(Navigator).first);
        final l10n = context.l10n;
        expect(l10n.localeName, expected);
        final previews = tester
            .widgetList<Image>(find.byType(Image))
            .map((image) => image.image)
            .whereType<AssetImage>()
            .where((image) => image.assetName.startsWith('assets/gallery/'));
        expect(previews, isNotEmpty);
        expect(previews.map((image) => image.assetName), everyElement(startsWith('assets/gallery/$expected/')));
        expect(find.byTooltip(l10n.openNavigationMenu), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.hotelBooking), findsOneWidget);
        expect(
          Directionality.of(context),
          ['ar', 'he'].contains(preferred.languageCode) ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
        tester.platformDispatcher.clearLocalesTestValue();
      }
    });
  }

  testWidgets('Arabic banking keeps each exchange equation in reading order', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(402, 874);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ar')];
      await tester.pumpWidget(const UiTemplatesApp());
      await tester.pumpAndSettle();
      final bankingCard = find.bySemanticsLabel(lookupAppLocalizations(const Locale('ar')).bankingSuperApp);
      await tester.ensureVisible(bankingCard);
      await tester.tap(bankingCard);
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(Navigator).first);
      final l10n = context.l10n;
      final equation = '${l10n.number(1)} EUR = ${l10n.number(1.17)} USD';
      final finder = find.text(equation);
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      final first = paragraph.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 1)).single;
      final last = paragraph
          .getBoxesForSelection(TextSelection(baseOffset: equation.length - 1, extentOffset: equation.length))
          .single;
      expect(first.left, lessThan(last.left));
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
      tester.platformDispatcher.clearLocalesTestValue();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    }
  });

  for (final (language, isAccented) in [('tr', true), ('el', true), ('el', false), ('en', true)]) {
    final l10n = lookupAppLocalizations(Locale(language));
    for (final title in [l10n.userInterfaceDesign, l10n.designSystemsLabel]) {
      final query = _upperCase(title, language, isAccented: isAccented);
      final galleryLabel = l10n.designCourse;
      testWidgets('$language course search matches $query through the gallery', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          tester.platformDispatcher.localesTestValue = [Locale(language)];
          await tester.pumpWidget(const UiTemplatesApp());
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel(galleryLabel));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextFormField), query);
          await tester.pumpAndSettle();

          expect(find.text(title), findsOneWidget);
          await tester.ensureVisible(find.text(title));
          expect(find.text(title).hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
          tester.platformDispatcher.clearLocalesTestValue();
        }
      });
    }
  }

  for (final (language, locale) in [('Greek', 'el'), ('Turkish', 'tr')]) {
    final l10n = lookupAppLocalizations(Locale(locale));
    for (final (title, captions) in [
      (l10n.personalFinance, [l10n.addMoneyUpper, l10n.requestUpper, l10n.moreUpper]),
      (l10n.datingAndSocial, [l10n.portrait01Value(l10n.number(2)), l10n.askValue(l10n.theQuickestWayToMyHeart)]),
      (l10n.publicSocialFeed, [l10n.designSystems]),
    ]) {
      testWidgets('$language captions use the catalog spelling in $title', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          tester.view.physicalSize = const Size(430, 932);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.localesTestValue = [Locale(locale), const Locale('en')];
          await tester.pumpWidget(const UiTemplatesApp());
          await tester.pumpAndSettle();
          final card = find.bySemanticsLabel(title);
          expect(tester.element(card).l10n.localeName, locale);
          await tester.ensureVisible(card);
          await tester.tap(card);
          await tester.pumpAndSettle();

          for (final caption in captions) {
            expect(find.text(caption), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
          tester.platformDispatcher.clearLocalesTestValue();
          tester.view.reset();
        }
      });
    }
  }

  testWidgets('Arabic rating taps and accessibility values follow the displayed stars', (tester) async {
    double? selected;
    await tester.pumpWidget(
      LocalizedTestApp(
        locale: const Locale('ar'),
        home: Scaffold(
          body: Center(
            child: SmoothStarRating(size: 32, allowHalfRating: false, onRatingChanged: (value) => selected = value),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final stars = tester.getRect(find.byType(SmoothStarRating));
    await tester.tapAt(Offset(stars.right - 1, stars.center.dy));
    expect(selected, 1);
    await tester.tapAt(Offset(stars.left + 1, stars.center.dy));
    expect(selected, 5);
    final semantics = tester.widget<Semantics>(
      find.descendant(of: find.byType(SmoothStarRating), matching: find.byType(Semantics)).first,
    );
    final arabic = lookupAppLocalizations(const Locale('ar'));
    expect(semantics.properties.value, arabic.valueOutOfValue(arabic.number(0), arabic.number(5)));
    expect(semantics.properties.increasedValue, '1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic navigation opens from the leading edge and supports directional dragging', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.localesTestValue = const [Locale('ar'), Locale('en')];
      await tester.pumpWidget(const UiTemplatesApp());
      await tester.pumpAndSettle();

      final arabic = lookupAppLocalizations(const Locale('ar'));
      final open = find.byTooltip(arabic.openNavigationMenu);
      expect(Directionality.of(tester.element(open)), TextDirection.rtl);
      expect(tester.getCenter(open).dx, greaterThan(200));
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(arabic.help));
      await tester.pumpAndSettle();
      expect(find.text(arabic.helpTitle), findsOneWidget);

      await tester.dragFrom(const Offset(390, 400), const Offset(-260, 0));
      await tester.pumpAndSettle();
      expect(find.byTooltip(arabic.closeNavigationMenu), findsOneWidget);
      await tester.dragFrom(const Offset(170, 400), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.byTooltip(arabic.openNavigationMenu), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
      tester.platformDispatcher.clearLocalesTestValue();
      tester.view.reset();
    }
  });

  for (final language in ['nb', 'no']) {
    testWidgets('the real app selects Norwegian for $language-NO', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.platformDispatcher.localesTestValue = [Locale(language, 'NO'), const Locale('en')];
        await tester.pumpWidget(const UiTemplatesApp());
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(Scaffold).first);
        expect(context.l10n.localeName, language);
        final norwegian = lookupAppLocalizations(Locale(language));
        expect(find.byTooltip(norwegian.openNavigationMenu), findsOneWidget);
        expect(find.bySemanticsLabel(norwegian.hotelBooking), findsOneWidget);
        expect(find.bySemanticsLabel(english.hotelBooking), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
        tester.platformDispatcher.clearLocalesTestValue();
      }
    });
  }

  for (final language in ['he', 'iw']) {
    testWidgets('the real app selects Hebrew and RTL navigation for $language-IL', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.localesTestValue = [Locale(language, 'IL'), const Locale('en')];
        await tester.pumpWidget(const UiTemplatesApp());
        await tester.pumpAndSettle();

        final hebrew = lookupAppLocalizations(const Locale('he'));
        final open = find.byTooltip(hebrew.openNavigationMenu);
        final context = tester.element(open);
        expect(context.l10n.localeName, 'he');
        expect(Directionality.of(context), TextDirection.rtl);
        expect(tester.getCenter(open).dx, greaterThan(200));
        expect(find.bySemanticsLabel(hebrew.hotelBooking), findsOneWidget);
        expect(find.bySemanticsLabel(english.hotelBooking), findsNothing);
        await tester.tap(open);
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(hebrew.help));
        await tester.pumpAndSettle();
        expect(find.text(hebrew.helpTitle), findsOneWidget);
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
        tester.platformDispatcher.clearLocalesTestValue();
        tester.view.reset();
      }
    });
  }

  testWidgets('the real app selects French from the device language list', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      tester.platformDispatcher.localesTestValue = const [Locale('fr', 'FR'), Locale('en')];
      await tester.pumpWidget(const UiTemplatesApp());
      await tester.pumpAndSettle();

      final french = lookupAppLocalizations(const Locale('fr', 'FR'));
      final context = tester.element(find.byTooltip(french.openNavigationMenu));
      expect(context.l10n.localeName, 'fr_FR');
      expect(find.bySemanticsLabel(french.hotelBooking), findsOneWidget);
      expect(find.bySemanticsLabel(english.hotelBooking), findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
      tester.platformDispatcher.clearLocalesTestValue();
    }
  });

  testWidgets('dating translates an open conversation while preserving sent text and a draft', (tester) async {
    await _changeLanguage(tester, const DatingInboxScreen(appearance: AppAppearance.light), (locale) async {
      await tester.tap(find.bySemanticsLabel(english.openConversationWithValue('Ari')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'My own message 🍃');
      await tester.pump();
      final sendButton = find.ancestor(of: find.byTooltip(english.sendMessage), matching: find.byType(IconButton));
      expect(tester.widget<IconButton>(sendButton).onPressed, isNotNull);
      await tester.tap(find.byTooltip(english.sendMessage));
      await tester.pumpAndSettle();
      expect(find.text('My own message 🍃'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Unfinished draft');

      locale.value = const Locale('fr');
      await tester.pumpAndSettle();

      expect(find.text(_french.dealIKnowExactlyThePlace), findsOneWidget);
      expect(find.text(english.dealIKnowExactlyThePlace), findsNothing);
      expect(find.text('My own message 🍃'), findsOneWidget);
      expect(find.text('Unfinished draft'), findsOneWidget);
      expect(find.text(_french.messageHeading(_french.you.toUpperCase(), _french.nowUpper)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a private chat translates its contact and keeps user messages and a draft', (tester) async {
    await _changeLanguage(tester, const PrivateMessengerHomeScreen(), (locale) async {
      await tester.tap(
        find.bySemanticsLabel(RegExp('^${RegExp.escape(english.openPrivateChatWithValue(english.dad))}')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'See you soon 🍃');
      await tester.tap(find.byTooltip(english.sendMessage));
      await tester.pumpAndSettle();
      expect(find.text('See you soon 🍃'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Keep this draft');

      locale.value = const Locale('fr');
      await tester.pumpAndSettle();

      expect(find.text(_french.dad), findsOneWidget);
      expect(find.text(english.dad), findsNothing);
      expect(find.text('See you soon 🍃'), findsOneWidget);
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(find.text(_french.theGardenTableIsBooked), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('an open social thread translates the sample post and preserves a reply draft', (tester) async {
    await _changeLanguage(tester, const SocialFeedHomeScreen(), (locale) async {
      final post = english.smallInterfacesBecomeMemorableWhenEveryMotionExplainsWhereThe;
      await tester.tap(find.text(post));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'My reply 🍃');

      locale.value = const Locale('fr');
      await tester.pumpAndSettle();

      expect(find.text(_french.smallInterfacesBecomeMemorableWhenEveryMotionExplainsWhereThe), findsOneWidget);
      expect(find.text(post), findsNothing);
      expect(find.text('My reply 🍃'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('an open channel translates its identity while retaining subscription changes', (tester) async {
    await _changeLanguage(tester, const ChannelMessengerHomeScreen(), (locale) async {
      await tester.tap(find.text(english.designDispatch));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, english.subscribed));
      await tester.pumpAndSettle();

      locale.value = const Locale('fr');
      await tester.pumpAndSettle();

      expect(find.text(_french.designDispatch), findsOneWidget);
      expect(find.text(english.designDispatch), findsNothing);
      expect(find.widgetWithText(FilledButton, _french.subscribe), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('an open course translates its title while retaining its saved state', (tester) async {
    await _changeLanguage(tester, const DesignCourseHomeScreen(), (locale) async {
      await tester.tap(find.text(english.userInterfaceDesign));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(english.saveSampleCourse));
      await tester.pumpAndSettle();

      locale.value = const Locale('fr');
      await tester.pumpAndSettle();

      expect(find.text(_french.userInterfaceDesign), findsOneWidget);
      expect(find.text(english.userInterfaceDesign), findsNothing);
      expect(find.byTooltip(_french.removeSavedSampleCourse), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> _changeLanguage(
  WidgetTester tester,
  Widget home,
  Future<void> Function(ValueNotifier<Locale>) exercise,
) async {
  final locale = ValueNotifier(const Locale('en'));
  final semantics = tester.ensureSemantics();
  try {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    await tester.pumpWidget(
      ValueListenableBuilder(
        valueListenable: locale,
        builder: (context, value, child) => LocalizedTestApp(locale: value, home: home),
      ),
    );
    await tester.pumpAndSettle();
    await exercise(locale);
  } finally {
    semantics.dispose();
    locale.dispose();
    tester.view.reset();
  }
}

final _french = lookupAppLocalizations(const Locale('fr'));

String _upperCase(String text, String language, {required bool isAccented}) {
  final upper = (language == 'tr' ? text.replaceAll('i', 'İ') : text).toUpperCase();
  if (isAccented) return upper;
  const accented = 'ΆΈΉΊΌΎΏΪΫ';
  const plain = 'ΑΕΗΙΟΥΩΙΥ';
  return upper.split('').map((letter) {
    final index = accented.indexOf(letter);
    return index < 0 ? letter : plain[index];
  }).join();
}

const _pluralSamples = <int>[0, 1, 2, 3, 4, 5, 10, 11, 12, 20, 21, 22, 25, 101, 111];

String _pluralCategory(int count, String locale) => Intl.pluralLogic(
  count,
  locale: locale,
  zero: 'zero',
  one: 'one',
  two: 'two',
  few: 'few',
  many: 'many',
  other: 'other',
  useExplicitNumberCases: false,
);

({String variable, Map<String, String> branches})? _pluralMessage(String message) {
  final match = RegExp(r'^\{(\w+), *plural,').firstMatch(message);
  if (match == null) return null;
  final branches = <String, String>{};
  var index = match.end;
  while (true) {
    while (index < message.length && message[index] == ' ') {
      index++;
    }
    if (index >= message.length || message[index] == '}') break;
    final open = message.indexOf('{', index);
    var depth = 0;
    var end = open;
    for (; end < message.length; end++) {
      if (message[end] == '{') depth++;
      if (message[end] == '}' && --depth == 0) break;
    }
    branches[message.substring(index, open).trim()] = message.substring(open + 1, end);
    index = end + 1;
  }
  return (variable: match.group(1)!, branches: branches);
}

Map<String, dynamic> _catalog(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;
