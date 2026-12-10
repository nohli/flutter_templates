import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/features/templates/private_messenger/widgets/private_conversation_tile.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart' as app;

import 'support/simulator_semantics.dart';

const _matrixRevision = String.fromEnvironment('TEMPLATES_TEST_REVISION');

final l10n = lookupAppLocalizations(const Locale('en'));

final _templates = <({String cardLabel, String screenText})>[
  (cardLabel: l10n.hotelBooking, screenText: l10n.explore),
  (cardLabel: l10n.fitnessApp, screenText: l10n.myDiary),
  (cardLabel: l10n.designCourse, screenText: l10n.chooseYour),
  (cardLabel: l10n.personalFinance, screenText: l10n.moneyAndCryptoTogether),
  (cardLabel: l10n.datingAndSocial, screenText: l10n.curatedConnectionsTonight),
  (cardLabel: l10n.languageLearning, screenText: l10n.orderFoodWithConfidence),
  (cardLabel: l10n.publicSocialFeed, screenText: l10n.socialFeed),
  (cardLabel: l10n.bankingSuperApp, screenText: l10n.totalBalanceUpper),
  (cardLabel: l10n.channelMessenger, screenText: l10n.archivedChats),
  (cardLabel: l10n.privateMessenger, screenText: l10n.theGardenTableIsBooked),
];

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  awaitSimulatorSemantics(binding);
  setUp(() => binding.platformDispatcher.localesTestValue = const [Locale('en')]);
  tearDown(binding.platformDispatcher.clearLocalesTestValue);
  tearDownAll(() {
    final results = binding.results.map((name, result) => MapEntry(name, result == 'success'));
    binding.reportData = {
      ...?binding.reportData,
      'templatesTestRevision': _matrixRevision,
      'templatesTestResults': results,
    };
    debugPrint(
      'TEMPLATES_TEST_RESULTS ${jsonEncode({
        'completed': results.length,
        'failed': [for (final result in results.entries)
          if (!result.value) result.key],
      })}',
    );
  });

  for (var batchStart = 0; batchStart < _templates.length; batchStart += 2) {
    final batchEnd = batchStart + 2 < _templates.length ? batchStart + 2 : _templates.length;
    final templates = _templates.sublist(batchStart, batchEnd);
    final templateNames = templates.map((template) => template.cardLabel).join(' and ');
    final validatesCatalog = batchStart == 0;

    testWidgets('opens $templateNames in light and dark mode', (WidgetTester tester) async {
      await app.main();
      await _finishAnimations(tester);

      expect(find.text(AppIdentity.name), findsOneWidget);
      if (validatesCatalog) {
        final l10n = AppLocalizations.of(tester.element(find.text(AppIdentity.name)));
        expect(
          _templates.map((template) => template.cardLabel).toSet(),
          TemplateGalleryItem.items.map((item) => item.title(l10n)).toSet(),
        );
        if (_matrixRevision.isNotEmpty) {
          final runtime = {
            'kind': 'templates-sdk-matrix',
            'dart': kIsWeb ? 'web' : Platform.version,
            'harness': _matrixRevision,
            'os': kIsWeb ? 'web' : Platform.operatingSystemVersion,
            'viewport': {
              'width': tester.view.physicalSize.width / tester.view.devicePixelRatio,
              'height': tester.view.physicalSize.height / tester.view.devicePixelRatio,
              'topInset': tester.view.padding.top / tester.view.devicePixelRatio,
              'bottomInset': tester.view.padding.bottom / tester.view.devicePixelRatio,
              'leftInset': tester.view.padding.left / tester.view.devicePixelRatio,
              'rightInset': tester.view.padding.right / tester.view.devicePixelRatio,
            },
          };
          debugPrint('TEMPLATES_TEST_RUNTIME ${jsonEncode(runtime)}');
        }
      }

      for (final appearance in <({Brightness brightness, AppAppearance mode})>[
        (brightness: Brightness.light, mode: AppAppearance.light),
        (brightness: Brightness.dark, mode: AppAppearance.dark),
      ]) {
        debugPrint('  Select ${appearance.mode.name} appearance...');
        await _selectAppearance(tester, appearance.mode);
        debugPrint('✓ Selected ${appearance.mode.name} appearance');
        await _scrollGalleryToStart(tester, _templates.first.cardLabel);
        for (final template in templates) {
          debugPrint('  Open ${template.cardLabel}...');
          await _openTemplate(
            tester,
            brightness: appearance.brightness,
            cardLabel: template.cardLabel,
            screenText: template.screenText,
          );
          debugPrint('✓ Opened ${template.cardLabel}');
        }
      }
    });
  }

  testWidgets('keeps support actions reachable and the dark feedback keyboard surroundings dark', (
    WidgetTester tester,
  ) async {
    await app.main();
    await _finishAnimations(tester);
    await _selectAppearance(tester, AppAppearance.dark);

    for (final destination in <String>[l10n.help, l10n.feedback, l10n.inviteFriends]) {
      await tester.tap(find.byTooltip(l10n.openNavigationMenu));
      await _finishAnimations(tester);
      await tester.tap(find.text(destination));
      await _finishAnimations(tester);

      final action = find.byType(FilledButton);
      final supportScroll = find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(action, 200, scrollable: supportScroll);
      await _finishAnimations(tester);
      expect(action.hitTestable(), findsOneWidget, reason: destination);
    }

    await tester.tap(find.byTooltip(l10n.openNavigationMenu));
    await _finishAnimations(tester);
    await tester.tap(find.text(l10n.feedback));
    await _finishAnimations(tester);

    final feedbackField = find.byType(TextField);
    final feedbackScroll = find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(feedbackField, 200, scrollable: feedbackScroll);
    await _finishAnimations(tester);
    await tester.tap(feedbackField);
    await _finishAnimations(tester);

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(Theme.of(tester.element(feedbackField)).brightness, Brightness.dark);
    expect(scaffold.backgroundColor?.computeLuminance(), lessThan(.5));
    expect(find.text(l10n.feedbackDescription), findsOneWidget);
  });

  testWidgets('opens a dating conversation and sends a message', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);

    final card = find.bySemanticsLabel(l10n.datingAndSocial);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await _finishAnimations(tester);

    await tester.tap(find.byTooltip(l10n.openConversations));
    await _finishAnimations(tester);
    expect(find.text(l10n.messages), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(l10n.openConversationWithValue('Ari')));
    await _finishAnimations(tester);
    expect(find.text(l10n.youAndValueFoundALittleCommonGround('Ari')), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Coffee at six?');
    await tester.tap(find.byTooltip(l10n.sendMessage));
    await _finishAnimations(tester);
    expect(find.text('Coffee at six?'), findsOneWidget);
  });

  testWidgets('completes a language lesson', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.languageLearning);

    await tester.tap(find.byKey(const ValueKey<String>('language-current-lesson')));
    await _finishAnimations(tester);
    await tester.tap(find.text(l10n.unCafSilVousPlaT));
    await tester.pump();
    expect(find.text(l10n.perfectThatsAPoliteWayToOrder), findsOneWidget);
    await tester.tap(find.text(l10n.continueAction));
    await _finishAnimations(tester);
    expect(find.text(l10n.orderFoodWithConfidence), findsOneWidget);
  });

  testWidgets('reacts and publishes in the social feed', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.publicSocialFeed);

    await tester.tap(find.byIcon(Icons.favorite_border_rounded).first);
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.createAPost));
    await _finishAnimations(tester);
    await tester.enterText(find.byKey(const ValueKey<String>('social-composer')), 'A clear idea from the road.');
    await tester.tap(find.text(l10n.publish));
    await _finishAnimations(tester);
    expect(find.text('A clear idea from the road.'), findsOneWidget);
  });

  testWidgets('favorites and unfavorites a hotel', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.hotelBooking);

    final favorite = find.byTooltip(l10n.favoriteValue(l10n.grandRoyalHotel)).first;
    await tester.tap(favorite);
    await tester.pump(const Duration(milliseconds: 300));

    final removeFavorite = find.byTooltip(l10n.removeValueFromFavorites(l10n.grandRoyalHotel)).first;
    expect(removeFavorite, findsOneWidget);
    expect(find.descendant(of: removeFavorite, matching: find.byIcon(Icons.favorite_rounded)), findsOneWidget);

    await tester.tap(removeFavorite);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byTooltip(l10n.favoriteValue(l10n.grandRoyalHotel)), findsWidgets);
  });

  testWidgets('sends money in the banking template', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.bankingSuperApp);

    await tester.tap(find.text(l10n.send));
    await _finishAnimations(tester);
    await tester.tap(find.text('Lea'));
    await tester.enterText(find.byKey(const ValueKey<String>('banking-transfer-amount')), '25');
    await tester.pumpAndSettle();
    final sendButton = find.widgetWithText(FilledButton, l10n.sendToValue('Lea')).hitTestable();
    expect(sendButton, findsOneWidget);
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
    expect(find.text(l10n.moneySentToValue('Lea')), findsOneWidget);
  });

  testWidgets('opens and reacts to a channel', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.channelMessenger);

    await tester.tap(find.widgetWithText(InkWell, l10n.channels));
    await _finishAnimations(tester);
    await tester.tap(find.text(l10n.designDispatch));
    await _finishAnimations(tester);
    const initialReactions = 127;
    final reaction = find.widgetWithText(ActionChip, l10n.number(initialReactions));
    await tester.ensureVisible(reaction);
    await _finishAnimations(tester);
    expect(reaction.hitTestable(), findsOneWidget);
    await tester.tap(reaction.hitTestable());
    await tester.pump();
    expect(find.widgetWithText(ActionChip, l10n.number(initialReactions + 1)), findsOneWidget);
  });

  testWidgets('opens a private chat and sends a message', (WidgetTester tester) async {
    await app.main();
    await _finishAnimations(tester);
    await _openGalleryTemplate(tester, l10n.privateMessenger);

    for (final destination in <({String label, String content})>[
      (label: l10n.updates, content: l10n.statusUpdates),
      (label: l10n.communities, content: l10n.neighbourhoodGarden),
      (label: l10n.calls, content: l10n.today1420GroupVideo),
      (label: l10n.chats, content: l10n.theGardenTableIsBooked),
    ]) {
      await tester.tap(find.bySemanticsLabel(destination.label).last);
      await _finishAnimations(tester);
      expect(find.textContaining(destination.content), findsWidgets);
    }

    await tester.tap(find.byType(PrivateConversationTile).first);
    await _finishAnimations(tester);
    await tester.enterText(find.byKey(const ValueKey<String>('private-chat-composer')), 'The terrace sounds perfect.');
    await tester.tap(find.byTooltip(l10n.sendMessage));
    await tester.pump();
    expect(find.text('The terrace sounds perfect.'), findsOneWidget);
  });

  testWidgets('Greek course search matches uppercase letters and accents', (WidgetTester tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('el')];
    try {
      await app.main();
      await _finishAnimations(tester);
      final greek = lookupAppLocalizations(const Locale('el'));
      await _openGalleryTemplate(tester, greek.designCourse);

      for (final (query, title) in [
        for (final title in [greek.userInterfaceDesign, greek.designSystemsLabel]) ...[
          (title.toUpperCase(), title),
          (_withoutGreekAccents(title.toUpperCase()), title),
        ],
      ]) {
        final search = find.byType(TextFormField);
        await tester.ensureVisible(search);
        await _finishAnimations(tester);
        await tester.enterText(search, query);
        await _finishAnimations(tester);

        final course = find.text(title);
        expect(course, findsOneWidget);
        await tester.ensureVisible(course);
        await _finishAnimations(tester);
        expect(course.hitTestable(), findsOneWidget);
      }
    } finally {
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
    }
  });
}

Future<void> _openGalleryTemplate(WidgetTester tester, String cardLabel) async {
  await _tapGalleryCard(tester, cardLabel);
  await _finishAnimations(tester);
}

Future<void> _openTemplate(
  WidgetTester tester, {
  required Brightness brightness,
  required String cardLabel,
  required String screenText,
}) async {
  await _tapGalleryCard(tester, cardLabel);
  await _finishAnimations(tester);

  final screenContent = find.text(screenText);
  expect(screenContent, findsOneWidget);
  expect(Theme.of(tester.element(screenContent)).brightness, brightness);

  await tester.binding.handlePopRoute();
  await _finishAnimations(tester);
  expect(find.bySemanticsLabel(cardLabel), findsOneWidget);
}

Future<void> _tapGalleryCard(WidgetTester tester, String cardLabel) async {
  final card = find.bySemanticsLabel(cardLabel);
  final galleryScroll = find.descendant(of: find.byType(GridView), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(card, 240, scrollable: galleryScroll);
  await _finishAnimations(tester);

  expect(card.hitTestable(), findsOneWidget);
  await tester.tap(card.hitTestable());
}

Future<void> _scrollGalleryToStart(WidgetTester tester, String firstCardLabel) async {
  final galleryScroll = find.descendant(of: find.byType(GridView), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(find.bySemanticsLabel(firstCardLabel), -240, scrollable: galleryScroll);
  await _finishAnimations(tester);
}

String _withoutGreekAccents(String text) {
  const accented = 'ΆΈΉΊΌΎΏΪΫ';
  const plain = 'ΑΕΗΙΟΥΩΙΥ';
  return text.split('').map((letter) {
    final index = accented.indexOf(letter);
    return index < 0 ? letter : plain[index];
  }).join();
}

Future<void> _selectAppearance(WidgetTester tester, AppAppearance appearance) async {
  final appearanceButton = find.descendant(of: find.byType(AppAppearanceButton), matching: find.byType(IconButton));
  expect(appearanceButton.hitTestable(), findsOneWidget);
  await tester.tap(appearanceButton.hitTestable());
  await _finishAnimations(tester);
  final option = find.byKey(ValueKey<String>('appearance-${appearance.name}'));
  expect(option.hitTestable(), findsOneWidget);
  await tester.tap(option.hitTestable());
  await _finishAnimations(tester);
  final label = switch (appearance) {
    AppAppearance.system => l10n.systemAppearance,
    AppAppearance.light => l10n.lightAppearance,
    AppAppearance.dark => l10n.darkAppearance,
  };
  expect(find.byTooltip(l10n.appearanceLabel(label)), findsOneWidget);
}

Future<void> _finishAnimations(WidgetTester tester) async {
  for (var frame = 0; frame < 8; frame++) {
    await tester.pump(const Duration(milliseconds: 125));
  }
  await tester.pump(const Duration(milliseconds: 16));
}
