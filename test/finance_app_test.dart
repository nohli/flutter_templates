import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_appearance.dart';
import 'package:templates/app/sdf_rounded_rectangle_border.dart';
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/features/gallery/template_gallery_artwork.dart';
import 'package:templates/features/templates/finance_app/finance_home_screen.dart';
import 'package:templates/features/templates/finance_app/widgets/balance_card.dart';
import 'package:templates/features/templates/finance_app/widgets/finance_bottom_bar.dart';
import 'package:templates/features/templates/finance_app/widgets/finance_entrance.dart';
import 'package:templates/features/templates/finance_app/widgets/quick_actions.dart';
import 'package:templates/features/templates/finance_app/widgets/spending_overview.dart';
import 'package:templates/l10n/localizations.dart';

import 'localized_test_app.dart';

void main() {
  testWidgets('finance overview presents the complete sample dashboard without layout errors', (
    WidgetTester tester,
  ) async {
    await _pumpFinance(tester);

    expect(find.text(english.personalFinanceUpper), findsOneWidget);
    expect(find.text(english.overview), findsOneWidget);
    expect(find.text(english.goodMorningAlex), findsOneWidget);
    expect(find.text(english.moneyAndCryptoTogether), findsOneWidget);
    expect(find.text(english.totalBalance), findsOneWidget);
    expect(find.text(english.valueThisMonth(english.percent(0.124, decimalDigits: 1))), findsOneWidget);
    expect(find.text(english.spending), findsWidgets);

    await tester.scrollUntilVisible(
      find.text(english.crypto),
      300,
      scrollable: find.descendant(of: find.byType(FinanceHomeScreen), matching: find.byType(Scrollable)).first,
    );

    expect(find.text('Bitcoin'), findsOneWidget);
    expect(find.text('Ethereum'), findsOneWidget);
    expect(find.text('Solana'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(english.recentActivity),
      300,
      scrollable: find.descendant(of: find.byType(FinanceHomeScreen), matching: find.byType(Scrollable)).first,
    );

    expect(find.text(english.recentActivity), findsOneWidget);
    expect(find.text(english.salary), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance back outline preserves display density and navigation', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 2.625;
    tester.view.physicalSize = const Size(1128.75, 2446.5);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      LocalizedTestApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const FinanceHomeScreen(appearance: AppAppearance.light)),
            ),
            child: const Text('Open finance'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open finance'));
    await tester.pumpAndSettle();
    final button = tester.widget<IconButton>(
      find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == english.backToTemplateGallery),
    );
    final outline = button.style!.shape!.resolve({})!;
    expect(outline, isA<SdfRoundedRectangleBorder>());
    expect((outline as SdfRoundedRectangleBorder).devicePixelRatio, 2.625);
    await tester.tap(find.byTooltip(english.backToTemplateGallery));
    await tester.pumpAndSettle();
    expect(find.text('Open finance'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance gallery artwork uses its real compact dashboard', (WidgetTester tester) async {
    final item = TemplateGalleryItem.items.singleWhere(
      (item) => item.destination == TemplateGalleryDestination.personalFinance,
    );
    await tester.pumpWidget(
      LocalizedTestApp(
        home: Center(
          child: SizedBox(width: 214, height: 143, child: TemplateGalleryArtwork(item: item)),
        ),
      ),
    );

    final imagePaths = tester
        .widgetList<Image>(find.descendant(of: find.byType(TemplateGalleryArtwork), matching: find.byType(Image)))
        .map((image) => (image.image as AssetImage).assetName);
    expect(imagePaths, everyElement('assets/gallery/en/personal-finance-screen.png'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance balance privacy and quick actions provide visible feedback', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpFinance(tester, devicePixelRatio: 2.625);
    final button = tester.widget<IconButton>(
      find.byWidgetPredicate((widget) => widget is IconButton && widget.tooltip == english.hideBalance),
    );
    final outline = button.style!.shape!.resolve({})!;
    expect(outline, isA<SdfRoundedRectangleBorder>());
    expect((outline as SdfRoundedRectangleBorder).devicePixelRatio, 2.625);

    expect(
      tester.getSemantics(find.bySemanticsLabel(english.send)),
      matchesSemantics(label: english.send, isButton: true, hasTapAction: true),
    );
    final balance = find.textContaining(english.money(24860.20, 'USD'));
    expect(balance, findsOneWidget);
    await tester.tap(find.byTooltip(english.hideBalance));
    await tester.pumpAndSettle();

    expect(balance, findsNothing);
    expect(find.byTooltip(english.showBalance), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(english.send));
    await tester.pump();

    expect(find.text(english.valueIsShownAsAnInterfacePreview(english.send)), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('finance transfer orbit routes every satellite action', (WidgetTester tester) async {
    await _pumpFinance(tester);

    for (final label in <String>[english.addMoney, english.request, english.more]) {
      await tester.tap(find.bySemanticsLabel(label));
      await tester.pump();
      expect(find.text(english.valueIsShownAsAnInterfacePreview(label)), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance actions become a readable list at maximum text size', (WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    var selectedAction = '';

    await tester.pumpWidget(
      LocalizedTestApp(
        home: MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(textScaler: const TextScaler.linear(3.2)),
          child: Scaffold(
            body: FinanceQuickActions(
              animation: const AlwaysStoppedAnimation<double>(1),
              onSelected: (String action) {
                selectedAction = action;
              },
            ),
          ),
        ),
      ),
    );

    expect(find.byType(OutlinedButton), findsNWidgets(4));
    await tester.tap(find.widgetWithText(OutlinedButton, english.request));
    expect(selectedAction, english.request);
    expect(tester.takeException(), isNull);
  });

  testWidgets('French balance metrics remain translated and reachable at maximum text size', (tester) async {
    await _pumpFinance(tester, size: const Size(320, 568), textScale: 3.2, locale: const Locale('fr'));
    final scrollable = find.descendant(of: find.byType(FinanceHomeScreen), matching: find.byType(Scrollable)).first;
    final french = lookupAppLocalizations(const Locale('fr'));
    for (final label in [french.income, french.spent]) {
      await tester.scrollUntilVisible(find.text(label), 180, scrollable: scrollable);
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(label).hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull, reason: label);
    }
    expect(find.text(english.income), findsNothing);
    expect(find.text(english.spent), findsNothing);
  });

  testWidgets('the balance chart follows the selected appearance', (WidgetTester tester) async {
    for (final appearance in <AppAppearance>[AppAppearance.light, AppAppearance.dark]) {
      await _pumpFinance(tester, appearance: appearance);

      final chart = find.byType(BalanceCard);
      final card = tester.widget<Container>(find.descendant(of: chart, matching: find.byType(Container)).first);
      final isDark = appearance == AppAppearance.dark;
      final theme = Theme.of(tester.element(chart));
      final background = (card.decoration! as BoxDecoration).color!;
      final axisIcon = tester.widget<Icon>(find.descendant(of: chart, matching: find.byIcon(Icons.north_east_rounded)));
      final accentLuminance = axisIcon.color!.computeLuminance();
      final backgroundLuminance = background.computeLuminance();
      final contrast = isDark
          ? (accentLuminance + 0.05) / (backgroundLuminance + 0.05)
          : (backgroundLuminance + 0.05) / (accentLuminance + 0.05);

      expect(theme.brightness, isDark ? Brightness.dark : Brightness.light);
      expect(backgroundLuminance < 0.5, isDark);
      expect(contrast, greaterThanOrEqualTo(4.5));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('finance navigation follows the selected appearance', (WidgetTester tester) async {
    for (final appearance in <AppAppearance>[AppAppearance.light, AppAppearance.dark]) {
      await _pumpFinance(tester, appearance: appearance);

      final context = tester.element(find.byType(FinanceBottomBar));
      final navigation = tester.widget<Material>(
        find.descendant(of: find.byType(FinanceBottomBar), matching: find.byType(Material)).first,
      );
      final isDark = appearance == AppAppearance.dark;
      expect(Theme.of(context).brightness, isDark ? Brightness.dark : Brightness.light, reason: appearance.name);
      expect(navigation.color!.computeLuminance() < .5, isDark, reason: appearance.name);
    }
  });

  testWidgets('finance navigation offers four tappable destinations', (WidgetTester tester) async {
    await _pumpFinance(tester);

    final navigation = find.byType(FinanceBottomBar);
    final destinations = find.descendant(of: navigation, matching: find.byType(InkWell));
    expect(destinations, findsNWidgets(4));
    for (final iconData in const <IconData>[
      Icons.home_rounded,
      Icons.swap_horiz_rounded,
      Icons.credit_card_rounded,
      Icons.person_rounded,
    ]) {
      final icon = find.descendant(of: navigation, matching: find.byIcon(iconData));
      expect(icon, findsOneWidget);
      expect(icon.hitTestable(), findsOneWidget);
    }
  });

  testWidgets('finance content enters progressively and replays when sections change', (WidgetTester tester) async {
    await _pumpFinance(tester, settle: false);

    final greetingEntrance = find.ancestor(
      of: find.text(english.goodMorningAlex),
      matching: find.byType(FinanceEntrance),
    );
    final greetingFade = find.descendant(of: greetingEntrance, matching: find.byType(FadeTransition));
    expect(tester.widget<FadeTransition>(greetingFade).opacity.value, lessThan(1));

    final progressIndicators = find.descendant(
      of: find.byType(SpendingOverview),
      matching: find.byType(LinearProgressIndicator),
    );
    final startingProgress = tester
        .widgetList<LinearProgressIndicator>(progressIndicators)
        .map((indicator) => indicator.value!)
        .toList();

    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(greetingFade).opacity.value, 1);
    final settledProgress = tester
        .widgetList<LinearProgressIndicator>(progressIndicators)
        .map((indicator) => indicator.value!)
        .toList();
    expect(settledProgress, hasLength(startingProgress.length));
    for (var index = 0; index < settledProgress.length; index++) {
      expect(settledProgress[index], greaterThan(startingProgress[index]));
    }

    await tester.tap(find.text(english.cards));
    await tester.pump();

    final cardEntrance = find.ancestor(
      of: find.text(english.manageYourSampleCardsAndLimits),
      matching: find.byType(FinanceEntrance),
    );
    final cardFade = find.descendant(of: cardEntrance, matching: find.byType(FadeTransition));
    expect(tester.widget<FadeTransition>(cardFade).opacity.value, lessThan(1));

    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(cardFade).opacity.value, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance activity filters the rendered transactions', (WidgetTester tester) async {
    await _pumpFinance(tester);

    await tester.scrollUntilVisible(
      find.text(english.seeAll),
      300,
      scrollable: find.descendant(of: find.byType(FinanceHomeScreen), matching: find.byType(Scrollable)).first,
    );
    final seeAllButton = find.widgetWithText(TextButton, english.seeAll);
    await Scrollable.ensureVisible(tester.element(seeAllButton), alignment: 0.5);
    await tester.pump();
    await tester.tap(seeAllButton);
    await tester.pumpAndSettle();

    expect(find.text(english.activity), findsWidgets);
    expect(find.text(english.salary), findsOneWidget);
    expect(find.text(english.greenMarket), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, english.income));
    await tester.pumpAndSettle();

    expect(find.text(english.salary), findsOneWidget);
    expect(find.text(english.greenMarket), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, english.spending));
    await tester.pumpAndSettle();

    expect(find.text(english.salary), findsNothing);
    expect(find.text(english.greenMarket), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance card and profile controls retain their state across navigation', (WidgetTester tester) async {
    await _pumpFinance(tester);

    await tester.tap(find.text(english.cards));
    await tester.pumpAndSettle();
    expect(find.text(english.active), findsOneWidget);

    await tester.tap(find.text(english.lockSampleCard));
    await tester.pumpAndSettle();
    expect(find.text(english.locked), findsOneWidget);
    expect(find.text(english.unlockSampleCard), findsOneWidget);

    await tester.tap(find.text(english.profile));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SwitchListTile, english.biometricSignIn));
    await tester.pump();

    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, english.biometricSignIn)).value, isTrue);

    await tester.tap(find.text(english.cards));
    await tester.pumpAndSettle();

    expect(find.text(english.locked), findsOneWidget);
    expect(find.text(english.unlockSampleCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('finance template remains usable on compact phone layouts', (WidgetTester tester) async {
    await _pumpFinance(tester, size: const Size(320, 568));

    for (final label in <String>[english.activity, english.cards, english.profile, english.home]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets('finance template remains usable at compact maximum text size', (WidgetTester tester) async {
    await _pumpFinance(tester, size: const Size(320, 568), textScale: 3.2);

    final navigationButtons = find.descendant(of: find.byType(FinanceBottomBar), matching: find.byType(TextButton));
    expect(navigationButtons, findsNWidgets(4));

    final destinations = <String, String>{
      english.activity: english.aClearViewOfEverySampleTransaction,
      english.cards: english.manageYourSampleCardsAndLimits,
      english.profile: 'Alex Rivera',
      english.home: english.goodMorningAlex,
    };
    for (final destination in destinations.entries) {
      final navigationScroll = find.descendant(of: find.byType(FinanceBottomBar), matching: find.byType(Scrollable));
      await tester.scrollUntilVisible(find.text(destination.key), 160, scrollable: navigationScroll);
      await tester.tap(find.text(destination.key).hitTestable());
      await tester.pump();
      expect(find.text(destination.value), findsOneWidget);
      expect(tester.takeException(), isNull, reason: destination.key);
    }
  });

  testWidgets('finance template honors reduced motion', (WidgetTester tester) async {
    await _pumpFinance(tester, disableAnimations: true);

    expect(
      tester.widgetList<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).map((switcher) => switcher.duration),
      everyElement(Duration.zero),
    );
    expect(
      tester
          .widgetList<FadeTransition>(
            find.descendant(of: find.byType(FinanceEntrance), matching: find.byType(FadeTransition)),
          )
          .map((transition) => transition.opacity.value),
      everyElement(1),
    );
    await tester.tap(find.text(english.cards));
    await tester.pump();
    expect(
      tester.widgetList<AnimatedContainer>(find.byType(AnimatedContainer)).map((container) => container.duration),
      everyElement(Duration.zero),
    );
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpFinance(
  WidgetTester tester, {
  Size size = const Size(430, 932),
  double devicePixelRatio = 1,
  double textScale = 1,
  AppAppearance appearance = AppAppearance.light,
  Locale locale = const Locale('en'),
  bool disableAnimations = false,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = devicePixelRatio;
  tester.view.physicalSize = size * devicePixelRatio;
  addTearDown(tester.view.reset);

  final mediaQuery = MediaQueryData.fromView(tester.view)
      .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: disableAnimations);
  await tester.pumpWidget(
    LocalizedTestApp(
      locale: locale,
      home: MediaQuery(
        data: mediaQuery,
        child: FinanceHomeScreen(appearance: appearance),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  }
}
