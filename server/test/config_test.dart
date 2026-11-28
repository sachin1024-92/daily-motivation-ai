import 'package:daily_motivation_coach_server/coach_server.dart';
import 'package:test/test.dart';

import 'helpers.dart';

void main() {
  Matcher configError(String part) => throwsA(isA<ConfigException>()
      .having((e) => e.message, 'message', contains(part)));

  test('XAI_API_KEY is required', () {
    expect(() => CoachConfig.fromEnvironment({}), configError('XAI_API_KEY'));
    expect(() => CoachConfig.fromEnvironment({'XAI_API_KEY': '   '}),
        configError('XAI_API_KEY'));
  });

  test('defaults', () {
    final c = CoachConfig.fromEnvironment({'XAI_API_KEY': testApiKey});
    expect(c.apiKey, testApiKey);
    expect(c.model, CoachConfig.defaultModel);
    expect(c.reasoningEffort, 'low');
    expect(c.port, 8080);
    expect(c.appToken, isNull);
    expect(c.ratePerMinute, 10);
    expect(c.dailyPerClient, 100);
    expect(c.dailyTotal, 2000);
    expect(c.trustProxy, isFalse);
  });

  test('reads every setting', () {
    final c = CoachConfig.fromEnvironment({
      'XAI_API_KEY': ' $testApiKey ',
      'GROK_MODEL': 'grok-4.3',
      'GROK_REASONING_EFFORT': 'none',
      'PORT': '9090',
      'APP_TOKEN': 'app-token-123',
      'RATE_LIMIT_PER_MINUTE': '3',
      'DAILY_LIMIT_PER_CLIENT': '20',
      'DAILY_LIMIT_TOTAL': '500',
      'TRUST_PROXY': 'true',
    });
    expect(c.apiKey, testApiKey);
    expect(c.model, 'grok-4.3');
    expect(c.reasoningEffort, 'none');
    expect(c.port, 9090);
    expect(c.appToken, 'app-token-123');
    expect(c.ratePerMinute, 3);
    expect(c.dailyPerClient, 20);
    expect(c.dailyTotal, 500);
    expect(c.trustedProxyHops, 1);
  });

  test('empty optional values fall back to defaults', () {
    final c = CoachConfig.fromEnvironment({
      'XAI_API_KEY': testApiKey,
      'GROK_MODEL': '',
      'APP_TOKEN': '  ',
      'PORT': '',
    });
    expect(c.model, CoachConfig.defaultModel);
    expect(c.appToken, isNull);
    expect(c.port, 8080);
  });

  test('GROK_REASONING_EFFORT=omit leaves the field out', () {
    for (final value in ['omit', 'OMIT', '']) {
      final c = CoachConfig.fromEnvironment(
          {'XAI_API_KEY': testApiKey, 'GROK_REASONING_EFFORT': value});
      expect(c.reasoningEffort, isNull, reason: value);
    }
  });

  test('TRUST_PROXY values', () {
    int hops(String value) => CoachConfig.fromEnvironment(
            {'XAI_API_KEY': testApiKey, 'TRUST_PROXY': value})
        .trustedProxyHops;
    expect(hops('false'), 0);
    expect(hops('FALSE'), 0);
    expect(hops('0'), 0);
    expect(hops('true'), 1);
    expect(hops('True'), 1);
    expect(hops('1'), 1);
    expect(hops('2'), 2);
    expect(() => hops('maybe'), configError('TRUST_PROXY'));
    expect(() => hops('-1'), configError('TRUST_PROXY'));
  });

  test('invalid numbers are rejected with the variable name', () {
    Map<String, String> env(String name, String value) =>
        {'XAI_API_KEY': testApiKey, name: value};
    expect(() => CoachConfig.fromEnvironment(env('PORT', 'eighty')),
        configError('PORT'));
    expect(() => CoachConfig.fromEnvironment(env('PORT', '70000')),
        configError('PORT'));
    expect(() => CoachConfig.fromEnvironment(env('RATE_LIMIT_PER_MINUTE', '0')),
        configError('RATE_LIMIT_PER_MINUTE'));
    expect(
        () => CoachConfig.fromEnvironment(env('DAILY_LIMIT_PER_CLIENT', '1.5')),
        configError('DAILY_LIMIT_PER_CLIENT'));
    expect(() => CoachConfig.fromEnvironment(env('DAILY_LIMIT_TOTAL', '-5')),
        configError('DAILY_LIMIT_TOTAL'));
  });

  test('error messages never contain the key', () {
    try {
      CoachConfig.fromEnvironment(
          {'XAI_API_KEY': testApiKey, 'PORT': 'not-a-port'});
      fail('should have thrown');
    } on ConfigException catch (e) {
      expect(e.toString(), isNot(contains(testApiKey)));
    }
  });
}
