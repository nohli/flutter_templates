import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Locale;
import 'package:templates/features/templates/design_course/models/category.dart';
import 'package:templates/l10n/localizations.dart';

void main() {
  for (final (language, isAccented) in [('tr', true), ('el', true), ('el', false), ('en', true)]) {
    final l10n = lookupAppLocalizations(Locale(language));
    final courses = Category.categoryList(l10n);

    for (final title in [l10n.userInterfaceDesign, l10n.designSystemsLabel]) {
      final query = _upperCase(title, language, isAccented: isAccented);
      final course = courses.singleWhere((course) => course.title == title);

      test('$language course search matches $query', () {
        expect(Category.matchingQuery(courses, query: query, language: language), [course]);
      });
    }
  }

  test('an empty search retains the catalog and an unmatched search is empty', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final courses = Category.categoryList(l10n);

    expect(Category.matchingQuery(courses, query: '', language: 'en'), courses);
    expect(Category.matchingQuery(courses, query: 'no matching course', language: 'en'), isEmpty);
  });
}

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
