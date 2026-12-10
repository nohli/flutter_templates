import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/font_licenses.dart';

void main() {
  test('bundled font license registration is idempotent at the registry boundary', () async {
    for (final asset in [
      'assets/fonts/WorkSans-LICENSE.txt',
      'assets/fonts/Roboto-LICENSE.txt',
      'assets/fonts/BricolageGrotesque-LICENSE.txt',
      'assets/fonts/Fraunces-LICENSE.txt',
      'assets/fonts/SpaceGrotesk-LICENSE.txt',
      'assets/licenses/smooth_star_rating-LICENSE.txt',
    ]) {
      rootBundle.evict(asset);
    }
    registerBundledFontLicenses();
    registerBundledFontLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    final bundledPackages = entries
        .expand((LicenseEntry entry) => entry.packages)
        .where(<String>{..._fontNames, 'Smooth Star Rating'}.contains)
        .toList(growable: false);

    expect(bundledPackages, containsAll(<String>[..._fontNames, 'Smooth Star Rating']));
    for (final package in <String>[..._fontNames, 'Smooth Star Rating']) {
      expect(bundledPackages.where((String candidate) => candidate == package), hasLength(1), reason: package);
    }
  });
}

const _fontNames = <String>['Work Sans', 'Roboto', 'Bricolage Grotesque', 'Fraunces', 'Space Grotesk'];
