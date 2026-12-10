import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/features/support/about_screen.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/features/support/external_actions.dart';
import 'package:templates/features/support/feedback_screen.dart';
import 'package:templates/app/font_licenses.dart';
import 'package:templates/features/support/help_screen.dart';
import 'package:templates/features/support/invite_friend_screen.dart';

import 'localized_test_app.dart';

const _fontLicenseAssets = <String>[
  'assets/fonts/WorkSans-LICENSE.txt',
  'assets/fonts/Roboto-LICENSE.txt',
  'assets/fonts/BricolageGrotesque-LICENSE.txt',
  'assets/fonts/Fraunces-LICENSE.txt',
  'assets/fonts/SpaceGrotesk-LICENSE.txt',
];

const _fontNames = <String>['Work Sans', 'Roboto', 'Bricolage Grotesque', 'Fraunces', 'Space Grotesk'];

void main() {
  testWidgets('feedback validates text and opens one truthful email draft', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/feedbackImage.png']);
    final launchResult = Completer<bool>();
    Uri? launchedUri;
    var launchCount = 0;
    await _pumpScreen(
      tester,
      FeedbackScreen(
        launcher: (Uri uri) {
          launchedUri = uri;
          launchCount += 1;
          return launchResult.future;
        },
      ),
    );

    expect(find.text(english.feedbackDescription), findsOneWidget);
    await tester.tap(find.text(english.send));
    await tester.pump();
    expect(find.text(english.feedbackRequired), findsOneWidget);
    expect(launchCount, 0);

    await tester.enterText(find.byType(TextField), '  The charts are clear.  ');
    await tester.tap(find.text(english.send));
    await tester.pump();
    expect(find.text(english.opening), findsOneWidget);
    await tester.tap(find.text(english.opening));
    expect(launchCount, 1);

    launchResult.complete(true);
    await tester.pumpAndSettle();

    expect(launchedUri?.queryParameters['body'], 'The charts are clear.');
    expect(find.text(english.emailReady), findsOneWidget);
  });

  testWidgets('feedback keeps the draft when no email app is available', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/feedbackImage.png']);
    await _pumpScreen(tester, FeedbackScreen(launcher: (_) async => false));

    await tester.enterText(find.byType(TextField), 'Please keep this draft.');
    await tester.tap(find.text(english.send));
    await tester.pumpAndSettle();

    expect(find.text(english.emailUnavailable(AppIdentity.supportEmail)), findsOneWidget);
    expect(find.text('Please keep this draft.'), findsOneWidget);
  });

  testWidgets('help opens support once and reports launcher failure', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/helpImage.png']);
    final launchResult = Completer<bool>();
    Uri? launchedUri;
    var launchCount = 0;
    await _pumpScreen(
      tester,
      HelpScreen(
        launcher: (Uri uri) {
          launchedUri = uri;
          launchCount += 1;
          return launchResult.future;
        },
      ),
    );

    await tester.tap(find.text(english.emailUs));
    await tester.pump();
    expect(find.text(english.opening), findsOneWidget);
    await tester.tap(find.text(english.opening));
    expect(launchCount, 1);

    launchResult.complete(false);
    await tester.pumpAndSettle();

    expect(launchedUri, supportEmailUri(english));
    expect(find.text(english.emailUnavailable(AppIdentity.supportEmail)), findsOneWidget);
  });

  testWidgets('invite sends one native share request with a nonempty origin', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/inviteImage.png']);
    final shareResult = Completer<void>();
    String? sharedText;
    Rect? sharedOrigin;
    var shareCount = 0;
    await _pumpScreen(
      tester,
      InviteFriendScreen(
        sharer: (String text, Rect origin) {
          sharedText = text;
          sharedOrigin = origin;
          shareCount += 1;
          return shareResult.future;
        },
      ),
    );

    await tester.tap(find.text(english.share));
    await tester.pump();
    expect(find.text(english.opening), findsOneWidget);
    await tester.tap(find.text(english.opening));
    expect(shareCount, 1);

    shareResult.complete();
    await tester.pumpAndSettle();

    expect(sharedText, inviteText(english));
    expect(sharedOrigin, isNotNull);
    expect(sharedOrigin!.isEmpty, isFalse);
  });

  testWidgets('invite remains usable when native sharing fails', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/inviteImage.png']);
    await _pumpScreen(tester, InviteFriendScreen(sharer: (_, _) => Future<void>.error(StateError('Unavailable'))));

    await tester.tap(find.text(english.share));
    await tester.pumpAndSettle();

    expect(find.text(english.sharingUnavailable), findsOneWidget);
    expect(find.text(english.share), findsOneWidget);
  });

  testWidgets('about exposes product source and portfolio links without persistent launch errors', (
    WidgetTester tester,
  ) async {
    final launchedUris = <Uri>[];
    await _pumpScreen(
      tester,
      AboutScreen(
        launcher: (Uri uri) async {
          launchedUris.add(uri);
          return false;
        },
      ),
      size: const Size(320, 568),
      platform: TargetPlatform.iOS,
    );

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.byType(TextButton), findsNWidgets(4));
    await tester.tap(find.text(english.sourceCode));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.privacyPolicy));
    await tester.pumpAndSettle();
    await tester.tap(find.text(english.developerPortfolio));
    await tester.pumpAndSettle();

    expect(launchedUris, <Uri>[AppIdentity.sourceUri, AppIdentity.privacyPolicyUri, AppIdentity.supportUri]);
    expect(find.text(english.trademarkDisclaimer), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('about also omits the upstream source link on Android', (WidgetTester tester) async {
    await _pumpScreen(tester, const AboutScreen(), platform: TargetPlatform.android);

    expect(find.text(english.sourceCode), findsOneWidget);
    expect(find.byType(TextButton), findsNWidgets(4));
  });

  testWidgets('about recovers cleanly when a native link launcher throws', (WidgetTester tester) async {
    await _pumpScreen(tester, AboutScreen(launcher: (_) => Future<bool>.error(StateError('Unavailable'))));

    final sourceLink = find.widgetWithText(TextButton, english.sourceCode);
    await tester.tap(sourceLink);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(tester.widget<TextButton>(sourceLink).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('successful support actions clear progress without showing errors', (WidgetTester tester) async {
    _evictAssets(<String>['assets/images/helpImage.png']);
    await _pumpScreen(tester, HelpScreen(launcher: (_) async => true));

    await tester.tap(find.text(english.emailUs));
    await tester.pumpAndSettle();

    expect(find.text(english.emailUnavailable(AppIdentity.supportEmail)), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, english.emailUs)).onPressed, isNotNull);

    await _pumpScreen(tester, AboutScreen(launcher: (_) async => true));
    final sourceLink = find.widgetWithText(TextButton, english.sourceCode);
    await tester.tap(sourceLink);
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(tester.widget<TextButton>(sourceLink).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending native actions may finish after their screens are disposed', (WidgetTester tester) async {
    _evictAssets(<String>[
      'assets/images/feedbackImage.png',
      'assets/images/helpImage.png',
      'assets/images/inviteImage.png',
    ]);

    final aboutResult = Completer<bool>();
    await _pumpScreen(tester, AboutScreen(launcher: (_) => aboutResult.future));
    await tester.tap(find.text(english.sourceCode));
    await tester.pump();
    await _pumpScreen(tester, const SizedBox());
    aboutResult.complete(true);
    await tester.pump();

    final helpResult = Completer<bool>();
    await _pumpScreen(tester, HelpScreen(launcher: (_) => helpResult.future));
    await tester.tap(find.text(english.emailUs));
    await tester.pump();
    await _pumpScreen(tester, const SizedBox());
    helpResult.complete(true);
    await tester.pump();

    final feedbackResult = Completer<bool>();
    await _pumpScreen(tester, FeedbackScreen(launcher: (_) => feedbackResult.future));
    await tester.enterText(find.byType(TextField), 'Keep this safe.');
    await tester.tap(find.text(english.send));
    await tester.pump();
    await _pumpScreen(tester, const SizedBox());
    feedbackResult.complete(true);
    await tester.pump();

    final shareResult = Completer<void>();
    await _pumpScreen(tester, InviteFriendScreen(sharer: (_, _) => shareResult.future));
    await tester.tap(find.text(english.share));
    await tester.pump();
    await _pumpScreen(tester, const SizedBox());
    shareResult.complete();
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('about opens native licenses with every bundled notice', (WidgetTester tester) async {
    _evictAssets(<String>[..._fontLicenseAssets, 'assets/licenses/smooth_star_rating-LICENSE.txt']);
    registerBundledFontLicenses();
    registerBundledFontLicenses();
    await _pumpScreen(tester, const AboutScreen());

    await tester.ensureVisible(find.text(english.openSourceLicenses));
    await tester.tap(find.text(english.openSourceLicenses));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
    final licenseScroll = find.descendant(of: find.byType(LicensePage), matching: find.byType(Scrollable)).first;
    for (final fontName in <String>[..._fontNames, 'Smooth Star Rating']) {
      await tester.scrollUntilVisible(find.text(fontName), 160, scrollable: licenseScroll);
      expect(find.text(fontName), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
}

Future<void> _pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(430, 932),
  TargetPlatform? platform,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    LocalizedTestApp(
      theme: platform == null ? null : ThemeData(platform: platform),
      home: Scaffold(body: screen),
    ),
  );
  await tester.pump();
}

void _evictAssets(Iterable<String> assets) {
  for (final asset in assets) {
    rootBundle.evict(asset);
  }
}
