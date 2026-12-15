import 'package:flutter_test/flutter_test.dart';
import 'package:templates/app/app_identity.dart';
import 'package:templates/features/support/external_actions.dart';
import 'package:templates/features/support/feedback_screen.dart' show feedbackEmailUri;

import '../localized_test_app.dart' show english;

void main() {
  test('contact settings use generic defaults or supplied build values', () {
    const isContactFixture = bool.fromEnvironment('IS_CONTACT_FIXTURE');

    expect(AppIdentity.supportEmail, isContactFixture ? 'support@sample.test' : 'support@example.com');
    expect(
      AppIdentity.privacyPolicyUri,
      Uri.parse(isContactFixture ? 'https://sample.test/privacy' : 'https://example.com/privacy'),
    );
    expect(developerPortfolioUri, Uri.parse(isContactFixture ? 'https://sample.test' : 'https://example.com'));
  });

  test('feedback email preserves spaces and reserved characters', () {
    final uri = feedbackEmailUri('Hotel & fitness + course? Yes.', english);

    expect(uri.scheme, 'mailto');
    expect(uri.path, AppIdentity.supportEmail);
    expect(uri.queryParameters, <String, String>{
      'subject': english.feedbackEmailSubject(AppIdentity.name),
      'body': 'Hotel & fitness + course? Yes.',
    });
    expect(uri.toString(), contains('subject=${Uri.encodeComponent(english.feedbackEmailSubject(AppIdentity.name))}'));
    expect(uri.toString(), contains('body=Hotel%20%26%20fitness%20%2B%20course%3F%20Yes.'));
    expect(uri.toString(), isNot(contains('+')));
  });

  test('support and sharing use the project contact details', () {
    expect(supportEmailUri(english).scheme, 'mailto');
    expect(supportEmailUri(english).path, AppIdentity.supportEmail);
    expect(supportEmailUri(english).queryParameters['subject'], english.supportEmailSubject(AppIdentity.name));
    expect(developerPortfolioUri, AppIdentity.supportUri);
    expect(inviteText(english), contains(AppIdentity.sourceUrl));
  });
}
