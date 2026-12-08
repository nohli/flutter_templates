import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/features/templates/channel_messenger/channel_detail_screen.dart';
import 'package:templates/features/templates/channel_messenger/channel_messenger_home_screen.dart';
import 'package:templates/features/templates/channel_messenger/channel_messenger_theme.dart';
import 'package:templates/l10n/localizations.dart';

import 'localized_test_app.dart';

void main() {
  test('channel messenger palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = ChannelMessengerTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  testWidgets('channel messenger filters folders and opens an interactive channel', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LocalizedTestApp(home: ChannelMessengerHomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text(english.studioCrew), findsOneWidget);
    await tester.tap(find.ancestor(of: find.text(english.channels).last, matching: find.byType(InkWell)));
    await tester.pumpAndSettle();
    expect(find.text(english.designDispatch), findsOneWidget);
    expect(find.text(english.citySignals), findsOneWidget);
    expect(find.text(english.studioCrew), findsNothing);

    await tester.tap(find.text(english.designDispatch));
    await tester.pumpAndSettle();
    expect(find.byType(ChannelDetailScreen), findsOneWidget);
    expect(find.text('127'), findsOneWidget);
    final reaction = find.widgetWithText(ActionChip, '127');
    await tester.ensureVisible(reaction);
    await tester.pumpAndSettle();
    expect(reaction.hitTestable(), findsOneWidget);
    await tester.tap(reaction.hitTestable());
    await tester.pump();
    expect(find.text('128'), findsOneWidget);
    await tester.tap(find.text(english.subscribed));
    await tester.pump();
    expect(find.text(english.subscribe), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a French group translates its details and message composer', (tester) async {
    final french = lookupAppLocalizations(const Locale('fr'));
    await tester.pumpWidget(const LocalizedTestApp(locale: Locale('fr'), home: ChannelMessengerHomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(french.studioCrew));
    await tester.pumpAndSettle();

    expect(find.text(french.sample5Members3Online), findsOneWidget);
    expect(find.text(french.thePrototypeIsReadyToTry), findsOneWidget);
    expect(find.text(french.iAddedTheFinalMotionPassTellMeWhatFeels), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).decoration?.hintText, french.message);
    expect(find.byTooltip(french.sendMessage), findsOneWidget);
    expect(find.text(english.sample5Members3Online), findsNothing);
    await tester.enterText(find.byType(TextField), 'Mon message');
    expect(find.text('Mon message'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('channel messenger exposes new conversation choices', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalizedTestApp(home: ChannelMessengerHomeScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(english.newMessage));
    await tester.pumpAndSettle();
    expect(find.text(english.startAConversation), findsOneWidget);
    expect(find.text(english.newGroup), findsOneWidget);
    expect(find.text(english.newChannel), findsOneWidget);
  });

  testWidgets('channel messenger follows its requested dark appearance', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalizedTestApp(home: ChannelMessengerHomeScreen(appearance: AppAppearance.dark)));
    await tester.pump();

    expect(Theme.of(tester.element(find.text(english.channels).first)).brightness, Brightness.dark);

    await tester.tap(find.ancestor(of: find.text(english.channels).last, matching: find.byType(InkWell)));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.designDispatch));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text(english.sample128KSubscribers))).brightness, Brightness.dark);
  });
}

double _contrastRatio(Color foreground, Color background) {
  final lighter = math.max(foreground.computeLuminance(), background.computeLuminance());
  final darker = math.min(foreground.computeLuminance(), background.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}
