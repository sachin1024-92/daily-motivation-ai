import 'package:momentum/data/quotes_data.dart';

/// A quote in English and, where there is one, Hindi. Authors are named only
/// where the attribution is well established; see tools/site/content_quotes.py.
class Quote {
  const Quote({
    required this.text,
    required this.author,
    this.textHi,
    this.authorHi,
    this.source,
    this.sourceHi,
  });

  final String text;
  final String author;
  final String? textHi;
  final String? authorHi;

  /// The work the quote comes from, when known.
  final String? source;
  final String? sourceHi;

  /// The wording for [languageCode]: Hindi for `hi` when there is a Hindi
  /// line, otherwise English.
  String textFor(String languageCode) =>
      languageCode == 'hi' ? (textHi ?? text) : text;

  String authorFor(String languageCode) =>
      languageCode == 'hi' ? (authorHi ?? author) : author;
}

/// The quotes shown on Home and sent as the daily reminder.
const List<Quote> defaultQuotes = sourcedQuotes;
