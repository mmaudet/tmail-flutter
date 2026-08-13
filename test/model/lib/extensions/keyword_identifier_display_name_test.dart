import 'package:flutter_test/flutter_test.dart';
import 'package:jmap_dart_client/jmap/mail/email/keyword_identifier.dart';
import 'package:model/extensions/keyword_identifier_extension.dart';

void main() {
  group('KeyWordIdentifierExtension.systemKeywordDisplayNames', () {
    test('contains all nine expected RFC 8621 keywords', () {
      const map = KeyWordIdentifierExtension.systemKeywordDisplayNames;

      expect(map.containsKey(r'$flagged'), isTrue);
      expect(map.containsKey(r'$junk'), isTrue);
      expect(map.containsKey(r'$important'), isTrue);
      expect(map.containsKey(r'$phishing'), isTrue);
      expect(map.containsKey(r'$answered'), isTrue);
      expect(map.containsKey(r'$forwarded'), isTrue);
      expect(map.containsKey(r'$draft'), isTrue);
      expect(map.containsKey(r'$seen'), isTrue);
      expect(map.containsKey(r'$notjunk'), isTrue);
    });

    test(r'$flagged maps to "Starred"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$flagged'],
        'Starred',
      );
    });

    test(r'$junk maps to "Spam"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$junk'],
        'Spam',
      );
    });

    test(r'$important maps to "Important"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$important'],
        'Important',
      );
    });

    test(r'$phishing maps to "Phishing"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$phishing'],
        'Phishing',
      );
    });

    test(r'$answered maps to "Answered"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$answered'],
        'Answered',
      );
    });

    test(r'$forwarded maps to "Forwarded"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$forwarded'],
        'Forwarded',
      );
    });

    test(r'$draft maps to "Draft"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$draft'],
        'Draft',
      );
    });

    test(r'$seen maps to "Read"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$seen'],
        'Read',
      );
    });

    test(r'$notjunk maps to "Not spam"', () {
      expect(
        KeyWordIdentifierExtension.systemKeywordDisplayNames[r'$notjunk'],
        'Not spam',
      );
    });
  });

  group('KeyWordIdentifierExtension.displayNameForKeyword', () {
    test('returns display name for known system keyword', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword(r'$flagged'),
        'Starred',
      );
    });

    test(r'returns display name for $junk', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword(r'$junk'),
        'Spam',
      );
    });

    test(r'returns display name for $important', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword(r'$important'),
        'Important',
      );
    });

    test('falls back to keyword string for unknown keyword', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword('newsletter'),
        'newsletter',
      );
    });

    test('falls back to keyword string for custom orphan keyword', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword('github'),
        'github',
      );
    });

    test('falls back to keyword string for tmail-specific keyword', () {
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword('needs-action'),
        'needs-action',
      );
    });

    test('is case-sensitive — wrong case falls back to raw keyword', () {
      // JMAP keywords are case-sensitive per RFC 8621.
      expect(
        KeyWordIdentifierExtension.displayNameForKeyword(r'$FLAGGED'),
        r'$FLAGGED', // not 'Starred'
      );
    });
  });

  group('KeyWordIdentifierExtension.systemKeywordDisplayNames is const', () {
    test('map is a compile-time constant', () {
      // Accessing a const map in a test proves it is constant.
      const map = KeyWordIdentifierExtension.systemKeywordDisplayNames;
      expect(map, isA<Map<String, String>>());
    });
  });
}
