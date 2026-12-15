import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/features/support/about_screen.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/app/app_theme.dart';
import 'package:templates/features/support/feedback_screen.dart';
import 'package:templates/features/support/help_screen.dart';
import 'package:templates/features/support/invite_friend_screen.dart';

import 'localized_test_app.dart';

void main() {
  testWidgets('illustrated support screens hide decorative artwork and keep readable tappable actions', (
    WidgetTester tester,
  ) async {
    final scenarios = <({Widget screen, String imagePath})>[
      (screen: HelpScreen(launcher: (_) async => false), imagePath: 'assets/images/helpImage.png'),
      (screen: FeedbackScreen(launcher: (_) async => false), imagePath: 'assets/images/feedbackImage.png'),
      (screen: InviteFriendScreen(sharer: (_, _) async {}), imagePath: 'assets/images/inviteImage.png'),
    ];

    for (final scenario in scenarios) {
      rootBundle.evict(scenario.imagePath);
      await _pumpScreen(tester, scenario.screen);

      expect(tester.widget<Image>(find.byType(Image)).excludeFromSemantics, isTrue);

      final action = find.byType(FilledButton);
      final style = tester.widget<FilledButton>(action).style!;
      final enabled = <WidgetState>{};
      expect(
        _contrastRatio(style.foregroundColor!.resolve(enabled)!, style.backgroundColor!.resolve(enabled)!),
        greaterThanOrEqualTo(4.5),
      );
      expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
      expect(action.hitTestable(), findsOneWidget);
    }
  });

  for (final brightness in Brightness.values) {
    testWidgets('feedback composer text and hint stay readable in ${brightness.name} appearance', (
      WidgetTester tester,
    ) async {
      rootBundle.evict('assets/images/feedbackImage.png');
      await _pumpScreen(tester, FeedbackScreen(launcher: (_) async => false), brightness: brightness);

      final composer = tester.widget<TextField>(find.byType(TextField));
      final surface = tester
          .widget<Container>(
            find
                .ancestor(
                  of: find.byType(TextField),
                  matching: find.byWidgetPredicate((Widget widget) => widget is Container && widget.color != null),
                )
                .first,
          )
          .color!;

      expect(_contrastRatio(composer.style!.color!, surface), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(composer.decoration!.hintStyle!.color!, surface), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('support actions stay visible and illustrations fit the viewport', (WidgetTester tester) async {
    final scenarios = <Widget>[
      HelpScreen(launcher: (_) async => false),
      FeedbackScreen(launcher: (_) async => false),
      InviteFriendScreen(sharer: (_, _) async {}),
    ];
    for (final viewport in <({Size size, double bottomInset})>[
      (size: const Size(430, 932), bottomInset: 34),
      (size: const Size(800, 600), bottomInset: 0),
      (size: const Size(600, 420), bottomInset: 0),
      (size: const Size(1600, 1024), bottomInset: 0),
    ]) {
      for (final screen in scenarios) {
        await _pumpScreen(tester, screen, size: viewport.size, bottomInset: viewport.bottomInset);
        final action = find.byType(FilledButton);
        final actionBounds = tester.getRect(action);
        final illustration = tester.getRect(find.byType(Image));

        expect(action.hitTestable(), findsOneWidget);
        expect(actionBounds.left, greaterThanOrEqualTo(0));
        expect(actionBounds.right, lessThanOrEqualTo(viewport.size.width));
        expect(actionBounds.bottom, lessThanOrEqualTo(viewport.size.height - viewport.bottomInset));
        expect(illustration.left, greaterThanOrEqualTo(0));
        expect(illustration.right, lessThanOrEqualTo(viewport.size.width));
        expect(illustration.bottom, lessThan(actionBounds.top));
      }
    }

    await _pumpScreen(tester, FeedbackScreen(launcher: (_) async => false));
    final descriptionBounds = tester.getRect(find.text(english.feedbackDescription));

    expect(descriptionBounds.left, greaterThanOrEqualTo(0));
    expect(descriptionBounds.right, lessThanOrEqualTo(430));
  });

  testWidgets('support actions stay inside asymmetric native safe areas', (WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 678);
    addTearDown(tester.view.reset);

    for (final screen in <Widget>[
      HelpScreen(launcher: (_) async => false),
      FeedbackScreen(launcher: (_) async => false),
      InviteFriendScreen(sharer: (_, _) async {}),
    ]) {
      for (final asset in ['helpImage', 'feedbackImage', 'inviteImage']) {
        rootBundle.evict('assets/images/$asset.png');
      }
      await tester.pumpWidget(
        LocalizedTestApp(
          theme: AppTheme.build(Brightness.dark),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(466, 678), padding: EdgeInsets.only(right: 84, bottom: 34)),
            child: Scaffold(body: screen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = find.byType(FilledButton);

      final bounds = tester.getRect(action);
      expect(action.hitTestable(), findsOneWidget);
      expect(bounds.left, greaterThanOrEqualTo(0));
      expect(bounds.right, lessThanOrEqualTo(466 - 84));
      expect(bounds.bottom, lessThanOrEqualTo(678 - 34));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('support screens follow the dark appearance with readable text and actions', (WidgetTester tester) async {
    final scenarios = <({Widget screen, String heading, String? imagePath, String? actionLabel})>[
      (
        screen: HelpScreen(launcher: (_) async => false),
        heading: english.helpTitle,
        imagePath: 'assets/images/helpImage.png',
        actionLabel: english.emailUs,
      ),
      (
        screen: FeedbackScreen(launcher: (_) async => false),
        heading: english.feedbackTitle,
        imagePath: 'assets/images/feedbackImage.png',
        actionLabel: english.send,
      ),
      (
        screen: InviteFriendScreen(sharer: (_, _) async {}),
        heading: english.inviteTitle,
        imagePath: 'assets/images/inviteImage.png',
        actionLabel: english.share,
      ),
      (screen: const AboutScreen(), heading: AppIdentity.name, imagePath: null, actionLabel: null),
    ];
    for (final scenario in scenarios) {
      if (scenario.imagePath case final imagePath?) rootBundle.evict(imagePath);
      await _pumpScreen(tester, scenario.screen, brightness: Brightness.dark);

      final screen = find.byWidget(scenario.screen);
      final background = tester.widget<ColoredBox>(
        find.descendant(of: screen, matching: find.byType(ColoredBox)).first,
      );
      final headingContext = tester.element(find.text(scenario.heading));
      final foreground = DefaultTextStyle.of(headingContext).style.color!;

      expect(Theme.of(headingContext).brightness, Brightness.dark);
      expect(_contrastRatio(foreground, background.color), greaterThanOrEqualTo(4.5));

      if (scenario.actionLabel case final actionLabel?) {
        final button = tester.widget<FilledButton>(find.widgetWithText(FilledButton, actionLabel));
        final enabled = <WidgetState>{};
        final buttonBackground = button.style!.backgroundColor!.resolve(enabled)!;
        final buttonForeground = button.style!.foregroundColor!.resolve(enabled)!;

        expect(_contrastRatio(buttonForeground, buttonBackground), greaterThanOrEqualTo(4.5));
      }
    }
  });

  testWidgets('about shows its notices and tappable links', (WidgetTester tester) async {
    await _pumpScreen(tester, const AboutScreen(), size: const Size(1024, 1366), platform: TargetPlatform.iOS);

    expect(find.text(english.sampleContentNotice), findsOneWidget);
    expect(find.text(english.trademarkDisclaimer), findsOneWidget);

    final links = find.byType(TextButton);
    expect(links, findsNWidgets(4));
    for (final label in <String>[
      english.sourceCode,
      english.openSourceLicenses,
      english.privacyPolicy,
      english.developerPortfolio,
    ]) {
      final link = find.widgetWithText(TextButton, label);
      expect(link, findsOneWidget);
      expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('support errors are announced as live regions', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    rootBundle.evict('assets/images/helpImage.png');
    await _pumpScreen(tester, HelpScreen(launcher: (_) async => false));

    await tester.tap(find.text(english.emailUs));
    await tester.pumpAndSettle();
    _expectLiveRegion(tester, english.emailUnavailable(AppIdentity.supportEmail));

    rootBundle.evict('assets/images/feedbackImage.png');
    await _pumpScreen(tester, FeedbackScreen(launcher: (_) async => false));

    await tester.tap(find.text(english.send));
    await tester.pump();
    _expectLiveRegion(tester, english.feedbackRequired);

    rootBundle.evict('assets/images/inviteImage.png');
    await _pumpScreen(tester, InviteFriendScreen(sharer: (_, _) => Future<void>.error(StateError('Unavailable'))));

    await tester.tap(find.text(english.share));
    await tester.pumpAndSettle();
    _expectLiveRegion(tester, english.sharingUnavailable);

    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('email launcher exceptions preserve drafts and leave retry controls enabled', (
    WidgetTester tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<bool> throwingLauncher(Uri _) => Future<bool>.error(StateError('Unavailable'));

    rootBundle.evict('assets/images/helpImage.png');
    await _pumpScreen(tester, HelpScreen(launcher: throwingLauncher));
    await tester.tap(find.text(english.emailUs));
    await tester.pumpAndSettle();
    _expectLiveRegion(tester, english.emailUnavailable(AppIdentity.supportEmail));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, english.emailUs)).onPressed, isNotNull);

    rootBundle.evict('assets/images/feedbackImage.png');
    await _pumpScreen(tester, FeedbackScreen(launcher: throwingLauncher));
    await tester.enterText(find.byType(TextField), 'Keep this draft');
    await tester.tap(find.text(english.send));
    await tester.pumpAndSettle();
    _expectLiveRegion(tester, english.emailUnavailable(AppIdentity.supportEmail));
    expect(tester.widget<TextField>(find.byType(TextField)).controller?.text, 'Keep this draft');
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, english.send)).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('invite anchors the share popover inside phone and iPad viewports', (WidgetTester tester) async {
    rootBundle.evict('assets/images/inviteImage.png');
    for (final size in <Size>[const Size(430, 932), const Size(1024, 1366)]) {
      Rect? sharedOrigin;
      await _pumpScreen(
        tester,
        InviteFriendScreen(
          sharer: (_, Rect origin) async {
            sharedOrigin = origin;
          },
        ),
        size: size,
      );
      final shareButton = find.widgetWithText(FilledButton, english.share);
      final shareButtonBounds = tester.getRect(shareButton);

      await tester.tap(shareButton);
      await tester.pumpAndSettle();

      expect(sharedOrigin, shareButtonBounds);
      expect(sharedOrigin!.isEmpty, isFalse);
      expect((Offset.zero & size).contains(sharedOrigin!.topLeft), isTrue);
      expect((Offset.zero & size).contains(sharedOrigin!.bottomRight), isTrue);
      expect(tester.takeException(), isNull);
    }
  });
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = foregroundLuminance > backgroundLuminance ? foregroundLuminance : backgroundLuminance;
  final darker = foregroundLuminance > backgroundLuminance ? backgroundLuminance : foregroundLuminance;

  return (lighter + 0.05) / (darker + 0.05);
}

void _expectLiveRegion(WidgetTester tester, String message) {
  final error = find.bySemanticsLabel(message);
  expect(error, findsOneWidget);
  expect(tester.getSemantics(error).flagsCollection.isLiveRegion, isTrue);
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(430, 932),
  TargetPlatform? platform,
  Brightness brightness = Brightness.light,
  double bottomInset = 0,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  Widget home = Scaffold(body: screen);
  if (bottomInset > 0) {
    home = MediaQuery(
      data: MediaQueryData(padding: EdgeInsets.only(bottom: bottomInset)),
      child: home,
    );
  }

  await tester.pumpWidget(
    LocalizedTestApp(
      theme: AppTheme.build(brightness).copyWith(platform: platform),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
}
