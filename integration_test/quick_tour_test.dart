import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:templates/app/app_drawer.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/features/templates/fitness_app/my_diary/meals_list_view.dart';
import 'package:templates/features/templates/fitness_app/my_diary/my_diary_screen.dart';
import 'package:templates/features/templates/fitness_app/training/training_screen.dart';
import 'package:templates/features/templates/private_messenger/widgets/private_conversation_tile.dart';
import 'package:templates/l10n/localizations.dart';
import 'package:templates/main.dart' as app;
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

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
    testWidgets('tour ${item?.destination.name ?? 'gallery and support'}', (tester) async {
      navigation.start();
      addTearDown(navigation.stop);
      await app.main();
      await tester.pump();
      final directory = await Directory('${Directory.systemTemp.path}/quick-tour').create();
      final checkpoint = File('${directory.path}/pending-${item?.destination.name ?? "support"}.txt');
      void starting(String name) => checkpoint.writeAsStringSync(name, flush: true);
      starting(item?.destination.name ?? 'gallery');
      final text = find.text;
      final tip = find.byTooltip;
      final semantics = find.bySemanticsLabel;
      Finder key(String value) => find.byKey(ValueKey<String>(value));

      Future<void> ready(Finder target) async {
        final timer = Stopwatch()..start();
        while (timer.elapsed < const Duration(seconds: 12)) {
          await tester.pump();
          final visible = target.hitTestable();
          if (visible.evaluate().isNotEmpty) {
            final route = ModalRoute.of(visible.evaluate().first);
            if (route == null || (route.isCurrent && (route.animation?.isCompleted ?? true))) return;
          }
        }
        final name = checkpoint.readAsStringSync();
        await File('${directory.path}/failed-$name.png').writeAsBytes(await binding.takeScreenshot('failure'));
        final visible = tester.widgetList<Text>(find.byType(Text).hitTestable()).map((w) => w.data).whereType<String>();
        fail('$name timed out waiting for $target. Visible: ${visible.take(30).join(" | ")}');
      }

      Future<void> tap(Finder target) async {
        await tester.pump();
        if (target.evaluate().isNotEmpty && target.hitTestable().evaluate().isEmpty) {
          await tester.ensureVisible(target.first);
        }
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
            // All meal cards share a separate entrance controller
            await ready(find.byWidgetPredicate((widget) => widget is MealsView && widget.animation.isCompleted));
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
          final bytes = await binding.takeScreenshot('frame');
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
      final drawer = tip('Open navigation menu');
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
        await shot('gallery', tip('Show one column'));
        await visit('gallery-single-column', tip('Show one column'), tip('Show multiple columns'));
        await tap(tip('Show multiple columns'));
        if (isTabletTour) await ready(tip('Show one column'));
        starting('navigation-menu');
        await openDrawer();
        await shot('navigation-menu', drawerItem('Help'));
        await visit('help', drawerItem('Help'), text('How can we help you?'));

        // Keep external handlers closed while exercising the actual app recovery UI.
        final messenger = tester.binding.defaultBinaryMessenger;
        final originalHandler = UrlLauncherPlatform.instance;
        final mail = _TourMailHandler();
        UrlLauncherPlatform.instance = mail;
        addTearDown(() => UrlLauncherPlatform.instance = originalHandler);
        final emailError = find.textContaining('No email app is available');
        starting('help-opening');
        await tap(find.byType(FilledButton));
        expect(mail.request?.scheme, 'mailto');
        expect(mail.request?.path, AppIdentity.supportEmail);
        await shot('help-opening', text('Opening…'));
        mail.response.complete(false);
        await shot('help-email-unavailable', emailError);
        await section('feedback', 'Feedback', text('Your Feedback'));
        await visit('feedback-required', text('Send'), text('Enter your feedback before sending.'));
        await tester.enterText(field, 'Quick tour draft');
        await shot('feedback-draft', text('Quick tour draft'));
        mail.response = Completer<bool>();
        await visit('feedback-opening', text('Send'), text('Opening…'));
        mail.response.complete(false);
        await shot('feedback-email-unavailable', emailError);
        mail.response = Completer<bool>()..complete(true);
        await visit('feedback-email-ready', text('Send'), find.textContaining('Your email app is ready.'));

        await section('invite', 'Invite friends', text('Invite Your Friends'));
        const share = MethodChannel('dev.fluttercommunity.plus/share');
        final shareResponse = Completer<void>();
        messenger.setMockMethodCallHandler(share, (_) async {
          await shareResponse.future;
          throw PlatformException(code: 'unavailable');
        });
        addTearDown(() => messenger.setMockMethodCallHandler(share, null));
        await visit('invite-opening', text('Share'), text('Opening…'));
        shareResponse.complete();
        await shot('invite-unavailable', text('Sharing is temporarily unavailable.'));
        await section('about', 'About', text('Open source'));
        final packages = find.byType(ListTile);
        starting('licenses');
        await tap(text('Open-source licenses'));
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
        await tap(drawerItem('Home'));
        await visit('appearance-menu', tip('Appearance: System'), key('appearance-system'));
        await tap(key('appearance-system'));
        await gone(key('appearance-system'));
      } else {
        final l10n = AppLocalizations.of(tester.element(grid));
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
            await shot('hotel', text('Explore'));
            await visit('hotel-calendar', text('Choose date'), text('Apply'));
            await back(text('Explore'));
            await visit('hotel-filters', text('Filter'), text('Filters'));
            await back(text('Explore'));
            await tester.enterText(field, 'unmatched');
            await tap(tip('Search sample hotels'));
            await shot('hotel-no-results', text('0 sample hotels'));
          case TemplateGalleryDestination.fitness:
            await shot('fitness-diary', text('My Diary'));
            await visit('fitness-training', semantics('Training'), text('Your program'));
          case TemplateGalleryDestination.designCourse:
            await shot('courses', text('Choose your'));
            await visit('course-detail', text('User Interface Design'), tip('Save sample course'));
            await back(text('Choose your'));
            await visit(
              'course-empty-category',
              text('Coding'),
              text('No sample courses are included in this category.'),
            );
            await tester.enterText(find.byType(TextFormField), 'unmatched');
            await shot('course-empty-search', text('No sample courses match your search.'));
          case TemplateGalleryDestination.personalFinance:
            await shot('finance', text('Money and crypto, together'));
            await visit('finance-preview', semantics('Send'), text('Send is shown as an interface preview.'));
            for (final (tab, heading) in [
              ('Activity', 'A clear view of every sample transaction.'),
              ('Cards', 'Manage your sample cards and limits.'),
              ('Profile', 'Demo profile'),
            ]) {
              await visit('finance-${tab.toLowerCase()}', semantics(tab), text(heading));
            }
          case TemplateGalleryDestination.dating:
            await shot('dating', text('CURATED CONNECTIONS / TONIGHT'));
            await visit('dating-inbox', tip('Open conversations'), text('Messages'));
            await visit(
              'dating-new-preview',
              tip('Start a conversation'),
              text('New conversations are ready to connect.'),
            );
            await visit(
              'dating-chat',
              semantics('Open conversation with Ari'),
              text('You and Ari found a little common ground.'),
            );
            await visit(
              'dating-details-preview',
              tip('Conversation details'),
              text('Conversation details are ready to connect.'),
            );
            await visit('dating-attachment-preview', tip('Add attachment'), text('Attachments are ready to connect.'));
            await back(text('Messages'));
            await back(tip('Open conversations'));
          case TemplateGalleryDestination.languageLearning:
            await shot('language', text('Order food with confidence'));
            await visit('language-lesson', key('language-current-lesson'), text('Choose the best reply'));
            await visit('lesson-incorrect', text('Bonne nuit!'), text('Almost. Pick the reply that orders a coffee.'));
            await visit(
              'lesson-correct',
              text('Un café, s’il vous plaît.'),
              text('Perfect — that’s a polite way to order.'),
            );
            await tap(text('Continue'));
          case TemplateGalleryDestination.socialFeed:
            await shot('social-feed', text('SOCIAL FEED'));
            await visit('social-following', text('Following'), text('FROM YOUR CIRCLE'));
            await visit('social-thread', text('Mara Chen'), text('Thread'));
            await tester.enterText(field, 'Sample reply');
            await visit('social-reply', tip('Send reply'), text('Reply published'));
            await back(text('SOCIAL FEED'));
            await visit('social-compose', tip('Create a post'), key('social-composer'));
            await tester.enterText(key('social-composer'), 'Sample tour post');
            await visit('social-published', text('Publish'), text('Sample tour post'));
          case TemplateGalleryDestination.bankingSuperApp:
            await shot('banking', text('TOTAL BALANCE'));
            await visit('bank-transfer', text('Send'), text('Send money'));
            await tap(text('Lea'));
            await visit(
              'bank-transfer-confirmation',
              find.widgetWithText(FilledButton, 'Send to Lea'),
              text('Money sent to Lea'),
            );
            for (final (tab, heading) in [
              ('Payments', 'New recipient'),
              ('Cards', 'Debit'),
              ('Benefits', 'WEEKEND ESCAPE'),
            ]) {
              await visit('bank-${tab.toLowerCase()}', semantics(tab), text(heading));
            }
          case TemplateGalleryDestination.channelMessenger:
            await shot('channels', text('Archived chats'));
            await visit('channel-message-sheet', tip('New message'), text('Start a conversation'));
            await back(text('Archived chats'));
            await visit('channels-unread', find.widgetWithText(InkWell, 'Unread'), text('Studio Crew'));
            await visit('group-conversation', text('Studio Crew'), text('5 members · 3 online'));
            await back(text('Archived chats'));
            await visit('channels-filter', find.widgetWithText(InkWell, 'Channels'), text('City Signals'));
            await visit('channel-detail', text('Design Dispatch'), text('Subscribed'));
            await back(text('Archived chats'));
          case TemplateGalleryDestination.privateMessenger:
            await shot('private-chats', text('The garden table is booked 🌿'));
            await visit('private-chat', find.byType(PrivateConversationTile).first, key('private-chat-composer'));
            await back(text('The garden table is booked 🌿'));
            for (final (tab, heading) in [
              ('Updates', 'Status updates'),
              ('Communities', l10n.neighbourhoodGarden),
              ('Calls', 'Group video'),
            ]) {
              await visit('private-${tab.toLowerCase()}', semantics(tab).last, find.textContaining(heading));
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
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invite friends'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Share');
    await tester.ensureVisible(button);
    final dir = Directory('${Directory.systemTemp.path}/quick-tour');
    final pending = File('${dir.path}/pending-share.txt');
    await pending.writeAsString('native-share-sheet', flush: true);
    await tester.tap(button.hitTestable());
    final deadline = DateTime.now().add(const Duration(seconds: 45));
    final receipt = File('${dir.path}/share-captured');
    while (!await receipt.exists()) {
      if (DateTime.now().isAfter(deadline)) fail('Native share sheet did not become visible');
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    names.add('native-share-sheet');
    await pending.delete();
  });
}
