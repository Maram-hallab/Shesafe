import 'package:flutter_test/flutter_test.dart';
import 'package:shesafe/l10n/strings.dart';

void main() {
  test('every text exists in French, Arabic and English', () {
    final fr = AppStrings.values['fr']!.keys.toSet();
    expect(AppStrings.values['ar']!.keys.toSet(), fr);
    expect(AppStrings.values['en']!.keys.toSet(), fr);
  });

  test('placeholders are the same in every language', () {
    final placeholder = RegExp(r'\{(\w+)\}');
    Set<String> names(String s) => placeholder.allMatches(s).map((m) => m.group(1)!).toSet();
    for (final key in AppStrings.values['fr']!.keys) {
      final expected = names(AppStrings.values['fr']![key]!);
      expect(names(AppStrings.values['ar']![key]!), expected, reason: key);
      expect(names(AppStrings.values['en']![key]!), expected, reason: key);
    }
  });
}
