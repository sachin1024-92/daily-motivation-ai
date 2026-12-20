import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// House rules that are easy to break by accident and cheap to check by
/// reading the source. Each test names the rule and lists every offender.

/// Characters beyond ASCII that the bundled fonts can draw.
const String _allowedSymbols = '·–—•…’‘“”×°½é';

/// The Devanagari wordmark, the only non-Latin text in the app.
const String _wordmark = 'पगडंडी';

List<File> _dartFiles(String dir) {
  final root = Directory(dir);
  if (!root.existsSync()) return <File>[];
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .toList()
    ..sort((File a, File b) => a.path.compareTo(b.path));
}

/// Lines of [file] that match [test], as "path:line: text".
List<String> _offences(File file, bool Function(String line) test) {
  final out = <String>[];
  final lines = file.readAsLinesSync();
  for (var i = 0; i < lines.length; i++) {
    if (test(lines[i])) {
      out.add('${file.path}:${i + 1}: ${lines[i].trim()}');
    }
  }
  return out;
}

bool _isComment(String line) {
  final t = line.trimLeft();
  return t.startsWith('//') || t.startsWith('*') || t.startsWith('/*');
}

void main() {
  final lib = _dartFiles('lib');

  test('there is source to check', () {
    expect(lib, isNotEmpty);
  });

  test('only characters the bundled fonts contain appear in lib/', () {
    final offences = <String>[];
    for (final File file in lib) {
      offences.addAll(
        _offences(file, (String line) {
          for (final int rune in line.runes) {
            if (rune < 0x80) continue;
            final char = String.fromCharCode(rune);
            if (_allowedSymbols.contains(char)) continue;
            if (_wordmark.contains(char)) continue;
            return true;
          }
          return false;
        }),
      );
    }
    expect(
      offences,
      isEmpty,
      reason:
          'These characters are not in the bundled fonts and would render '
          'as empty boxes. Use an Icon instead of an arrow, emoji or symbol.',
    );
  });

  test('nothing in lib/ reads the real clock for content', () {
    final offences = <String>[
      for (final File file in lib)
        ..._offences(
          file,
          (String line) => !_isComment(line) && line.contains('DateTime.now('),
        ),
    ];
    expect(
      offences,
      isEmpty,
      reason:
          'The demo is frozen at Demo.now. Use that for dates, and a '
          'Stopwatch or Ticker for live timers.',
    );
  });

  test('lib/ stays free of dart:io so the app also builds for the web', () {
    final offences = <String>[
      for (final File file in lib)
        ..._offences(file, (String line) => line.contains("'dart:io'")),
    ];
    expect(offences, isEmpty);
  });

  test('no deprecated colour API', () {
    final offences = <String>[
      for (final File file in lib)
        ..._offences(file, (String line) => line.contains('.withOpacity(')),
    ];
    expect(offences, isEmpty, reason: 'Use withValues(alpha: ...) instead.');
  });

  test('feature screens take their colours from the theme tokens', () {
    // The recap story paints on its own fixed, theme-independent palette.
    final offences = <String>[
      for (final File file in _dartFiles('lib/features'))
        if (!file.path.contains('/recap/'))
          ..._offences(
            file,
            (String line) =>
                !_isComment(line) &&
                (line.contains('Color(0x') ||
                    line.contains('Color.fromARGB(') ||
                    line.contains('Color.fromRGBO(')),
          ),
    ];
    expect(
      offences,
      isEmpty,
      reason: 'Read colours from context.pg (see core/theme/tokens.dart).',
    );
  });

  test('no leftovers', () {
    final marker = RegExp(
      r'\bTODO\b|\bFIXME\b|\bXXX\b|lorem ipsum|coming soon',
      caseSensitive: false,
    );
    final offences = <String>[
      for (final File file in lib)
        ..._offences(file, (String line) => marker.hasMatch(line)),
    ];
    expect(offences, isEmpty);
  });

  test('no other product is named anywhere in the project', () {
    // Built from fragments so this file does not trip its own rule.
    final names = RegExp(
      <String>[
        'ko' 'moot',
        'str' 'ava',
        'all' 'trails',
        'out' 'dooractive',
        'wiki' 'loc',
        'gaia ' 'gps',
      ].join('|'),
      caseSensitive: false,
    );
    final files = <File>[
      ...lib,
      ..._dartFiles('test'),
      File('README.md'),
      File('pubspec.yaml'),
      File('web/index.html'),
      File('web/manifest.json'),
      File('android/app/src/main/AndroidManifest.xml'),
    ].where((File f) => f.existsSync());
    final offences = <String>[
      for (final File file in files)
        ..._offences(file, (String line) => names.hasMatch(line)),
    ];
    expect(offences, isEmpty);
  });
}
