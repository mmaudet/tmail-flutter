import 'package:flutter_test/flutter_test.dart';
import 'package:labels/model/label.dart';
import 'package:labels/model/label_origin.dart';

void main() {
  group('LabelOrigin enum', () {
    test('has exactly three values', () {
      expect(LabelOrigin.values.length, 3);
    });

    test('values are system, user, orphan', () {
      expect(
        LabelOrigin.values,
        containsAll([LabelOrigin.system, LabelOrigin.user, LabelOrigin.orphan]),
      );
    });

    test('name property matches string representation', () {
      expect(LabelOrigin.system.name, 'system');
      expect(LabelOrigin.user.name, 'user');
      expect(LabelOrigin.orphan.name, 'orphan');
    });
  });

  group('Label.origin field', () {
    test('defaults to null (backward compatible)', () {
      final label = Label();
      expect(label.origin, isNull);
    });

    test('accepts LabelOrigin.system', () {
      final label = Label(origin: LabelOrigin.system);
      expect(label.origin, LabelOrigin.system);
    });

    test('accepts LabelOrigin.user', () {
      final label = Label(origin: LabelOrigin.user);
      expect(label.origin, LabelOrigin.user);
    });

    test('accepts LabelOrigin.orphan', () {
      final label = Label(origin: LabelOrigin.orphan);
      expect(label.origin, LabelOrigin.orphan);
    });

    test(
      'origin is excluded from Equatable props — two labels equal regardless of origin',
      () {
        final label1 = Label(
          displayName: 'Starred',
          origin: LabelOrigin.system,
        );
        final label2 = Label(displayName: 'Starred', origin: LabelOrigin.user);
        final label3 = Label(displayName: 'Starred', origin: null);

        // All three must be considered equal (same displayName, no id/keyword/etc.)
        expect(label1, equals(label2));
        expect(label1, equals(label3));
        expect(label2, equals(label3));
      },
    );

    test(
      'origin is excluded from Equatable props — labels with different data are still unequal',
      () {
        final label1 = Label(displayName: 'Spam', origin: LabelOrigin.system);
        final label2 = Label(
          displayName: 'NotSpam',
          origin: LabelOrigin.system,
        );

        expect(label1, isNot(equals(label2)));
      },
    );

    test('origin is NOT serialised to JSON', () {
      final label = Label(displayName: 'Test', origin: LabelOrigin.system);
      final json = label.toJson();

      expect(json.containsKey('origin'), isFalse);
    });

    test('origin remains null after fromJson (not deserialised)', () {
      final json = {'displayName': 'Test'};
      final label = Label.fromJson(json);

      expect(label.origin, isNull);
    });
  });
}
