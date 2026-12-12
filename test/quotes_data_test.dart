import 'package:flutter_test/flutter_test.dart';
import 'package:momentum/data/quotes_data.dart';
import 'package:momentum/models/quote.dart';

void main() {
  test('every quote has English and Hindi wording and an author', () {
    expect(sourcedQuotes, hasLength(85));
    for (final quote in sourcedQuotes) {
      expect(quote.text.trim(), isNotEmpty);
      expect(quote.author.trim(), isNotEmpty);
      expect(quote.textHi?.trim(), isNotEmpty, reason: quote.text);
      expect(quote.authorHi?.trim(), isNotEmpty, reason: quote.text);
    }
  });

  test('no quote appears twice', () {
    expect(sourcedQuotes.map((q) => q.text).toSet(),
        hasLength(sourcedQuotes.length));
  });

  test('a cited work is given in both languages; our own lines cite none',
      () {
    for (final quote in sourcedQuotes) {
      expect(quote.sourceHi == null, quote.source == null, reason: quote.text);
      if (quote.author == 'Momentum') expect(quote.source, isNull);
    }
    // Most quotes by a named author name the work they are from.
    final named = sourcedQuotes.where((q) => q.author != 'Momentum');
    expect(named.where((q) => q.source != null).length,
        greaterThanOrEqualTo(named.length - 1));
  });

  test('wording follows the language, falling back to English', () {
    const both = Quote(text: 'Begin.', author: 'A', textHi: 'शुरू.', authorHi: 'अ');
    expect(both.textFor('hi'), 'शुरू.');
    expect(both.authorFor('hi'), 'अ');
    expect(both.textFor('en'), 'Begin.');
    const englishOnly = Quote(text: 'Begin.', author: 'A');
    expect(englishOnly.textFor('hi'), 'Begin.');
    expect(englishOnly.authorFor('hi'), 'A');
  });

  test('the app shows the sourced quotes', () {
    expect(defaultQuotes, same(sourcedQuotes));
  });
}
