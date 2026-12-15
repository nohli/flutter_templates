import 'dart:convert';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:templates/features/gallery/models/template_gallery_item.dart';
import 'package:templates/l10n/localizations.dart';

import '../generated/localization_messages.dart';
import '../localized_test_app.dart' show english;

void main() {
  final source = _catalog('en');
  final keys = source.keys.where((key) => !key.startsWith('@')).toSet();
  final pluralKeys = keys.where((key) => _pluralMessage(source[key] as String) != null).toList();

  test('generated delegates use the standalone Material and Cupertino libraries', () {
    expect(AppLocalizations.localizationsDelegates, [
      AppLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
    ]);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    test('${locale.toLanguageTag()} resolves its catalog and bundled gallery artwork', () async {
      expect(GlobalMaterialLocalizations.delegate.isSupported(locale), isTrue);
      expect(GlobalCupertinoLocalizations.delegate.isSupported(locale), isTrue);
      expect(GlobalWidgetsLocalizations.delegate.isSupported(locale), isTrue);
      final l10n = await AppLocalizations.delegate.load(locale);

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
    });
  }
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
