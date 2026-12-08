import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/features/templates/banking_super_app/banking_app_theme.dart';
import 'package:templates/features/templates/banking_super_app/banking_home_screen.dart';
import 'package:templates/features/templates/banking_super_app/banking_transfer_screen.dart';
import 'package:templates/l10n/localizations.dart';

import 'localized_test_app.dart';

void main() {
  test('banking palettes keep readable text and controls', () {
    for (final brightness in Brightness.values) {
      final colors = BankingAppTheme.build(brightness).colorScheme;
      expect(_contrastRatio(colors.onSurface, colors.surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.onPrimary, colors.primary), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(colors.outline, colors.surface), greaterThanOrEqualTo(3));
    }
  });

  testWidgets('banking template hides balances, sends money, and freezes a card', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(430, 932);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LocalizedTestApp(home: BankingHomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text(english.banking), findsOneWidget);
    expect(find.text(english.money(8942.70, 'EUR')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip(english.hideBalance));
    await tester.pumpAndSettle();
    expect(find.text(english.money(8942.70, 'EUR')), findsNothing);
    expect(find.byTooltip(english.showBalance), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text(english.send));
    await tester.pumpAndSettle();
    expect(find.byType(BankingTransferScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Lea'));
    await tester.enterText(find.byKey(const ValueKey<String>('banking-transfer-amount')), '25');
    await tester.tap(find.text(english.sendToValue('Lea')));
    await tester.pumpAndSettle();
    expect(find.text(english.moneySentToValue('Lea')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.credit_card_rounded));
    await tester.pumpAndSettle();
    expect(find.text(english.cards), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text(english.freezeCard));
    await tester.pumpAndSettle();
    expect(find.text(english.paymentsArePaused), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('banking template follows its requested dark appearance', (WidgetTester tester) async {
    await tester.pumpWidget(const LocalizedTestApp(home: BankingHomeScreen(appearance: AppAppearance.dark)));
    await tester.pump();

    expect(Theme.of(tester.element(find.text(english.totalBalanceUpper))).brightness, Brightness.dark);

    await tester.tap(find.text(english.send));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text(english.sendMoney))).brightness, Brightness.dark);
  });

  testWidgets('banking dashboard fits a 390-point phone', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LocalizedTestApp(home: BankingHomeScreen()));
    await tester.pumpAndSettle();

    expect(find.text(english.money(8942.70, 'EUR')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('banking transfer stays usable above the keyboard', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874)
      ..viewInsets = const FakeViewPadding(bottom: 350);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LocalizedTestApp(home: BankingTransferScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lea'));
    await tester.enterText(find.byKey(const ValueKey<String>('banking-transfer-amount')), '25');
    final sendButton = find.widgetWithText(FilledButton, english.sendToValue('Lea'));

    expect(sendButton.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('banking transfer stays usable when the keyboard opens after amount entry', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(402, 874);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const LocalizedTestApp(home: BankingHomeScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.send));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lea'));
    await tester.enterText(find.byKey(const ValueKey<String>('banking-transfer-amount')), '25');
    tester.view.viewInsets = const FakeViewPadding(bottom: 350);
    await tester.pumpAndSettle();

    final sendButton = find.widgetWithText(FilledButton, english.sendToValue('Lea'));
    expect(sendButton.hitTestable(), findsOneWidget);
    expect(tester.getRect(sendButton).bottom, lessThanOrEqualTo(874 - 350));
    await tester.tap(sendButton);
    await tester.pumpAndSettle();
    expect(find.text(english.moneySentToValue('Lea')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

double _contrastRatio(Color foreground, Color background) {
  final lighter = math.max(foreground.computeLuminance(), background.computeLuminance());
  final darker = math.min(foreground.computeLuminance(), background.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}
