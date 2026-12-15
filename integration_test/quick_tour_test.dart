import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageByteFormat;

import 'package:flutter/rendering.dart' show OffsetLayer;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:templates/app/app_drawer.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/features/support/external_actions.dart' show inviteText;
import 'package:templates/features/templates/fitness_app/my_diary/meals_list_view.dart';
import 'package:templates/features/templates/fitness_app/my_diary/my_diary_screen.dart';
import 'package:templates/features/templates/fitness_app/training/training_screen.dart';
import 'package:templates/features/templates/private_messenger/widgets/private_conversation_tile.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart' as app;
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import 'support/simulator_semantics.dart';

const _shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
const _linuxShareChannel = BasicMessageChannel<Object?>(
  'dev.flutter.pigeon.url_launcher_linux.UrlLauncherApi.launchUrl',
  StandardMessageCodec(),
);

class _TourMailHandler extends UrlLauncherPlatform {
  @override
  Null get linkDelegate => null;

  var response = Completer<bool>();
  Uri? request;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) {
    request = Uri.parse(url);
    return response.future;
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  awaitSimulatorSemantics(binding);
  final isDesktop = Platform.isLinux || Platform.isMacOS || Platform.isWindows;
  Future<List<int>> capture(String name) async {
    if (!isDesktop) return binding.takeScreenshot(name);

    // Desktop runners have no integration_test screenshot method
    final view = binding.renderViews.single;
    final image = await (view.debugLayer! as OffsetLayer).toImage(view.paintBounds);
    try {
      final png = (await image.toByteData(format: ImageByteFormat.png))!;

      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      image.dispose();
    }
  }

  final tabletRequest = File('${Directory.systemTemp.path}/quick-tour-tablet.json');
  final tabletSelection = Platform.isAndroid && tabletRequest.existsSync()
      ? (jsonDecode(tabletRequest.readAsStringSync()) as List?)?.cast<String>().toSet()
      : null;
  final isTabletTour = Platform.isAndroid && tabletRequest.existsSync();
  final navigation = Stopwatch();
  final captures = Stopwatch();
  final names = <String>[];
  tearDownAll(() {
    binding.reportData = {
      'screens': names,
      if (isTabletTour) ...{
        'tablet_selection': tabletSelection?.toList(),
        'cases': binding.results.map((name, result) => MapEntry(name, result == 'success')),
      },
      'navigation_ms': navigation.elapsedMilliseconds - captures.elapsedMilliseconds,
      'capture_ms': captures.elapsedMilliseconds,
    };
  });
  for (final item in <TemplateGalleryItem?>[null, ...TemplateGalleryItem.items]) {
    if (tabletSelection != null && item?.destination == TemplateGalleryDestination.languageLearning) continue;
    final isDesktopSupportTour = isDesktop && item == null;
    testWidgets('tour ${item?.destination.name ?? 'gallery and support'}', (tester) async {
      navigation.start();
      addTearDown(navigation.stop);
      await app.main();
      await tester.pump();
      final directory = await Directory('${Directory.systemTemp.path}/quick-tour').create();
      final checkpoint = File('${directory.path}/pending-${item?.destination.name ?? "support"}.txt');
      void starting(String name) => checkpoint.writeAsStringSync(name, flush: true);
      starting(item?.destination.name ?? 'gallery');
      late final l10n = AppLocalizations.of(tester.element(find.byType(Navigator).first));
      final text = find.text;
      final tip = find.byTooltip;
      final semantics = find.bySemanticsLabel;
      Finder key(String value) => find.byKey(ValueKey<String>(value));

      Future<void> ready(Finder target, {bool mustBeVisible = true}) async {
        final timer = Stopwatch()..start();
        final match = mustBeVisible ? target.hitTestable() : target;
        while (timer.elapsed < const Duration(seconds: 12)) {
          await tester.pump();
          final elements = match.evaluate();
          if (elements.isNotEmpty) {
            final route = ModalRoute.of(elements.first);
            if (route == null || (route.isCurrent && (route.animation?.isCompleted ?? true))) return;
          }
        }
        final name = checkpoint.readAsStringSync();
        await File('${directory.path}/failed-$name.png').writeAsBytes(await capture('failure'));
        final visible = tester.widgetList<Text>(find.byType(Text).hitTestable()).map((w) => w.data).whereType<String>();
        fail('$name timed out waiting for $target. Visible: ${visible.take(30).join(" | ")}');
      }

      Future<void> reveal(Finder target) async {
        final isOffscreen = target.evaluate().isNotEmpty && target.hitTestable().evaluate().isEmpty;
        if (isOffscreen) {
          await tester.ensureVisible(target.first);
        }
      }

      Future<void> tap(Finder target) async {
        await tester.pump();
        await reveal(target);
        await ready(target);
        await tester.tap(target.hitTestable().first);
        await tester.pump();
      }

      Future<void> gone(Finder target) async {
        final timer = Stopwatch()..start();
        while (target.evaluate().isNotEmpty && timer.elapsed < const Duration(seconds: 12)) {
          await tester.pump();
        }
        expect(target, findsNothing);
      }

      Future<void> settleTransitions() async {
        await tester.pumpAndSettle(
          const Duration(milliseconds: 16),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 12),
        );
      }

      Future<void> shot(String name, Finder target) async {
        starting(name);
        if (isDesktopSupportTour) await reveal(target);
        await ready(target);
        expect(tester.takeException(), isNull, reason: name);
        final notice = find.ancestor(of: target, matching: find.byType(SnackBar));
        if (notice.evaluate().isNotEmpty) {
          await ready(
            find.byWidgetPredicate((widget) => widget is SnackBar && (widget.animation?.isCompleted ?? true)),
          );
        }
        // The fitness diary has a continuous water animation. Wait for its
        // section's entrance controller instead of waiting for every animation.
        if (item?.destination == TemplateGalleryDestination.fitness) {
          await ready(
            find.byWidgetPredicate(
              (widget) => switch (widget) {
                MyDiaryScreen() => name == 'fitness-diary' && widget.animation.isCompleted,
                TrainingScreen() => name == 'fitness-training' && widget.animation.isCompleted,
                _ => false,
              },
            ),
          );
          if (name == 'fitness-diary') {
            // The meal cards can be below the viewport on short screens
            await ready(
              find.byWidgetPredicate((widget) => widget is MealsView && widget.animation.isCompleted),
              mustBeVisible: false,
            );
          }
        } else {
          await settleTransitions();
        }
        await ready(target);
        final frame = binding.endOfFrame;
        await tester.pump();
        await frame;
        if (tabletSelection == null || tabletSelection.contains(name)) {
          captures.start();
          final bytes = await capture('frame');
          await File('${directory.path}/$name.png').writeAsBytes(bytes, flush: true);
          binding.reportData?.remove('screenshots');
          captures.stop();
          names.add(name);
        }
        if (notice.evaluate().isNotEmpty) await gone(find.byType(SnackBar));
      }

      Future<void> visit(String name, Finder control, Finder target) async {
        starting(name);
        await tap(control);
        await shot(name, target);
      }

      Future<void> back(Finder target) async {
        await binding.handlePopRoute();
        await ready(target);
      }

      final grid = find.byType(GridView);
      final field = find.byType(TextField);
      final drawer = tip(l10n.openNavigationMenu);
      final drawerPanel = find.byType(AppDrawer);
      Finder drawerItem(String label) =>
          isTabletTour ? find.descendant(of: drawerPanel, matching: text(label)) : text(label);
      Future<void> openDrawer() async {
        await tap(drawer);
        if (isTabletTour) {
          await ready(find.byWidgetPredicate((widget) => widget is AppDrawer && widget.drawerAnimation.isCompleted));
        }
      }

      Future<void> section(String name, String label, Finder target) async {
        await openDrawer();
        await visit(name, drawerItem(label), target);
      }

      await binding.convertFlutterSurfaceToImage();
      if (item == null) {
        await shot('gallery', tip(l10n.showOneColumn));
        await visit('gallery-single-column', tip(l10n.showOneColumn), tip(l10n.showMultipleColumns));
        await tap(tip(l10n.showMultipleColumns));
        if (isTabletTour) await ready(tip(l10n.showOneColumn));
        starting('navigation-menu');
        await openDrawer();
        await shot('navigation-menu', drawerItem(l10n.help));
        await visit('help', drawerItem(l10n.help), text(l10n.helpTitle));

        // Keep external handlers closed while exercising the actual app recovery UI.
        final messenger = tester.binding.defaultBinaryMessenger;
        final originalHandler = UrlLauncherPlatform.instance;
        final mail = _TourMailHandler();
        UrlLauncherPlatform.instance = mail;
        addTearDown(() => UrlLauncherPlatform.instance = originalHandler);
        final emailError = find.textContaining(l10n.emailUnavailable(AppIdentity.supportEmail));
        starting('help-opening');
        await tap(find.byType(FilledButton));
        expect(mail.request?.scheme, 'mailto');
        expect(mail.request?.path, AppIdentity.supportEmail);
        await shot('help-opening', text(l10n.opening));
        mail.response.complete(false);
        await shot('help-email-unavailable', emailError);
        await section('feedback', l10n.feedback, text(l10n.feedbackTitle));
        await visit('feedback-required', text(l10n.send), text(l10n.feedbackRequired));
        await tester.enterText(field, 'Quick tour draft');
        await shot('feedback-draft', text('Quick tour draft'));
        mail.response = Completer<bool>();
        await visit('feedback-opening', text(l10n.send), text(l10n.opening));
        mail.response.complete(false);
        await shot('feedback-email-unavailable', emailError);
        mail.response = Completer<bool>()..complete(true);
        await visit('feedback-email-ready', text(l10n.send), find.textContaining(l10n.emailReady));

        await section('invite', l10n.inviteFriends, text(l10n.inviteTitle));
        final shareResponse = Completer<void>();
        if (Platform.isLinux) {
          messenger.setMockDecodedMessageHandler(_linuxShareChannel, (_) async {
            await shareResponse.future;

            return ['unavailable'];
          });
          addTearDown(() => messenger.setMockDecodedMessageHandler(_linuxShareChannel, null));
        } else {
          messenger.setMockMethodCallHandler(_shareChannel, (_) async {
            await shareResponse.future;
            throw PlatformException(code: 'unavailable');
          });
          addTearDown(() => messenger.setMockMethodCallHandler(_shareChannel, null));
        }
        await visit('invite-opening', text(l10n.share), text(l10n.opening));
        shareResponse.complete();
        await shot('invite-unavailable', text(l10n.sharingUnavailable));
        await section('about', l10n.about, text(l10n.openSource));
        final packages = find.byType(ListTile);
        starting('licenses');
        await tap(text(l10n.openSourceLicenses));
        // Package rows belong to a nested Navigator. Await the outer page transition too.
        await ready(find.byType(LicensePage));
        await shot('licenses', packages);
        final package = tester
            .widget<Text>(find.descendant(of: packages.at(1), matching: find.byType(Text)).first)
            .data!;
        await visit('license-detail', packages.at(1), find.textContaining(RegExp('copyright', caseSensitive: false)));
        expect(text(package), findsWidgets);
        // Compact layouts have a nested Back button. Wide layouts return directly to About.
        final licensePage = find.byType(LicensePage);
        final licenseBack = find.descendant(of: licensePage, matching: find.byType(BackButton));
        for (var depth = 0; depth < 2 && licensePage.evaluate().isNotEmpty; depth++) {
          await tap(licenseBack);
          await settleTransitions();
        }
        await gone(licensePage);
        await ready(drawer);
        await openDrawer();
        await tap(drawerItem(l10n.home));
        await visit('appearance-menu', tip(l10n.appearanceLabel(l10n.systemAppearance)), key('appearance-system'));
        await tap(key('appearance-system'));
        await gone(key('appearance-system'));
      } else {
        final label = item.title(l10n);
        starting(label);
        final card = semantics(label);
        await tester.scrollUntilVisible(
          card,
          220,
          scrollable: find.descendant(of: grid, matching: find.byType(Scrollable)).first,
        );
        await tap(card);
        switch (item.destination) {
          case TemplateGalleryDestination.hotelBooking:
            await shot('hotel', text(l10n.explore));
            await visit('hotel-calendar', text(l10n.chooseDate), text(l10n.apply));
            await back(text(l10n.explore));
            await visit('hotel-filters', text(l10n.filter), text(l10n.filters));
            await back(text(l10n.explore));
            await tester.enterText(field, 'unmatched');
            await tap(tip(l10n.searchSampleHotels));
            await shot('hotel-no-results', text(l10n.valueSampleHotels(0)));
          case TemplateGalleryDestination.fitness:
            await shot('fitness-diary', text(l10n.myDiary));
            await visit('fitness-training', semantics(l10n.training), text(l10n.yourProgram));
          case TemplateGalleryDestination.designCourse:
            await shot('courses', text(l10n.chooseYour));
            await visit('course-detail', text(l10n.userInterfaceDesign), tip(l10n.saveSampleCourse));
            await back(text(l10n.chooseYour));
            await visit(
              'course-empty-category',
              text(l10n.coding),
              text(l10n.noSampleCoursesAreIncludedInThisCategory),
            );
            await tester.enterText(find.byType(TextFormField), 'unmatched');
            await shot('course-empty-search', text(l10n.noSampleCoursesMatchYourSearch));
          case TemplateGalleryDestination.personalFinance:
            await shot('finance', text(l10n.moneyAndCryptoTogether));
            final send = semantics(l10n.send);
            starting('finance-preview');
            final isSendOffscreen = send.hitTestable().evaluate().isEmpty;
            if (isSendOffscreen) {
              final overview = find.byKey(const PageStorageKey<String>('finance-overview'));
              final overviewScroll = find.descendant(of: overview, matching: find.byType(Scrollable));
              await tester.scrollUntilVisible(send, 200, scrollable: overviewScroll);
            }
            await visit('finance-preview', send, text(l10n.valueIsShownAsAnInterfacePreview(l10n.send)));
            for (final (name, tab, heading) in [
              ('activity', l10n.activity, l10n.aClearViewOfEverySampleTransaction),
              ('cards', l10n.cards, l10n.manageYourSampleCardsAndLimits),
              ('profile', l10n.profile, l10n.demoProfile),
            ]) {
              await visit('finance-$name', semantics(tab), text(heading));
            }
          case TemplateGalleryDestination.dating:
            await shot('dating', text(l10n.curatedConnectionsTonight));
            await visit('dating-inbox', tip(l10n.openConversations), text(l10n.messages));
            await visit(
              'dating-new-preview',
              tip(l10n.startAConversation),
              text(l10n.newConversationsAreReadyToConnect),
            );
            await visit(
              'dating-chat',
              semantics(l10n.openConversationWithValue('Ari')),
              text(l10n.youAndValueFoundALittleCommonGround('Ari')),
            );
            await visit(
              'dating-details-preview',
              tip(l10n.conversationDetails),
              text(l10n.conversationDetailsAreReadyToConnect),
            );
            await visit('dating-attachment-preview', tip(l10n.addAttachment), text(l10n.attachmentsAreReadyToConnect));
            await back(text(l10n.messages));
            await back(tip(l10n.openConversations));
          case TemplateGalleryDestination.languageLearning:
            await shot('language', text(l10n.orderFoodWithConfidence));
            await visit('language-lesson', key('language-current-lesson'), text(l10n.chooseTheBestReply));
            await visit('lesson-incorrect', text(l10n.bonneNuit), text(l10n.almostPickTheReplyThatOrdersACoffee));
            await visit('lesson-correct', text(l10n.unCafSilVousPlaT), text(l10n.perfectThatsAPoliteWayToOrder));
            await tap(text(l10n.continueAction));
          case TemplateGalleryDestination.socialFeed:
            await shot('social-feed', text(l10n.socialFeed));
            await visit('social-following', text(l10n.following), text(l10n.fromYourCircle));
            await visit('social-thread', text('Mara Chen'), text(l10n.thread));
            await tester.enterText(field, 'Sample reply');
            await visit('social-reply', tip(l10n.sendReply), text(l10n.replyPublished));
            await back(text(l10n.socialFeed));
            await visit('social-compose', tip(l10n.createAPost), key('social-composer'));
            await tester.enterText(key('social-composer'), 'Sample tour post');
            await visit('social-published', text(l10n.publish), text('Sample tour post'));
          case TemplateGalleryDestination.bankingSuperApp:
            await shot('banking', text(l10n.totalBalanceUpper));
            await visit('bank-transfer', text(l10n.send), text(l10n.sendMoney));
            await tap(text('Lea'));
            await visit(
              'bank-transfer-confirmation',
              find.widgetWithText(FilledButton, l10n.sendToValue('Lea')),
              text(l10n.moneySentToValue('Lea')),
            );
            for (final (name, tab, heading) in [
              ('payments', l10n.payments, l10n.newRecipient),
              ('cards', l10n.cards, l10n.debit),
              ('benefits', l10n.benefits, l10n.weekendEscape),
            ]) {
              await visit('bank-$name', semantics(tab), text(heading));
            }
          case TemplateGalleryDestination.channelMessenger:
            await shot('channels', text(l10n.archivedChats));
            await visit('channel-message-sheet', tip(l10n.newMessage), text(l10n.startAConversation));
            await back(text(l10n.archivedChats));
            await visit('channels-unread', find.widgetWithText(InkWell, l10n.unread), text(l10n.studioCrew));
            await visit('group-conversation', text(l10n.studioCrew), text(l10n.sample5Members3Online));
            await back(text(l10n.archivedChats));
            await visit('channels-filter', find.widgetWithText(InkWell, l10n.channels), text(l10n.citySignals));
            await visit('channel-detail', text(l10n.designDispatch), text(l10n.subscribed));
            await back(text(l10n.archivedChats));
          case TemplateGalleryDestination.privateMessenger:
            await shot('private-chats', text(l10n.theGardenTableIsBooked));
            await visit('private-chat', find.byType(PrivateConversationTile).first, key('private-chat-composer'));
            await back(text(l10n.theGardenTableIsBooked));
            for (final (name, tab, heading) in [
              ('updates', l10n.updates, l10n.statusUpdates),
              ('communities', l10n.communities, l10n.neighbourhoodGarden),
              ('calls', l10n.calls, l10n.today1420GroupVideo),
            ]) {
              await visit('private-$name', semantics(tab).last, find.textContaining(heading));
            }
        }
        await back(grid);
      }
      await checkpoint.delete();
    });
  }

  if (tabletSelection != null) return;
  testWidgets('tour native share sheet', (tester) async {
    navigation.start();
    addTearDown(navigation.stop);
    await app.main();
    await tester.pumpAndSettle();
    final l10n = AppLocalizations.of(tester.element(find.byType(Navigator).first));
    await tester.tap(find.byTooltip(l10n.openNavigationMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.inviteFriends));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, l10n.share);
    await tester.ensureVisible(button);
    await tester.pump();
    final messenger = tester.binding.defaultBinaryMessenger;
    final mailtoRequests = <Uri>[];
    final requests = <MethodCall>[];
    if (Platform.isLinux) {
      // Linux hands the invite to the email launcher instead of a share sheet
      messenger.setMockDecodedMessageHandler(_linuxShareChannel, (message) async {
        mailtoRequests.add(Uri.parse((message as List<Object?>).single as String));

        return [null];
      });
      addTearDown(() => messenger.setMockDecodedMessageHandler(_linuxShareChannel, null));
    } else {
      messenger.setMockMethodCallHandler(_shareChannel, (call) async {
        requests.add(call);
        // Forwards the request so the real share sheet opens
        final reply = await messenger.delegate.send(_shareChannel.name, _shareChannel.codec.encodeMethodCall(call));

        return reply == null ? null : _shareChannel.codec.decodeEnvelope(reply);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_shareChannel, null));
    }
    await tester.tap(button.hitTestable());
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (requests.isEmpty && mailtoRequests.isEmpty) {
      if (DateTime.now().isAfter(deadline)) fail('Share did not reach the platform launcher');
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (Platform.isLinux) {
      expect(mailtoRequests.single.scheme, 'mailto');
      expect(mailtoRequests.single.queryParameters['body'], inviteText(l10n));
    } else {
      expect(requests.single.method, 'share');
      expect((requests.single.arguments as Map<Object?, Object?>)['text'], inviteText(l10n));
    }
  });
}
