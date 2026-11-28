/// Thrown when the environment does not describe a usable server.
///
/// The message never contains the value of a secret.
class ConfigException implements Exception {
  ConfigException(this.message);

  final String message;

  @override
  String toString() => 'ConfigException: $message';
}

/// Server settings, read from environment variables.
class CoachConfig {
  CoachConfig({
    required this.apiKey,
    this.model = defaultModel,
    this.reasoningEffort = defaultReasoningEffort,
    this.port = 8080,
    this.appToken,
    this.ratePerMinute = 10,
    this.dailyPerClient = 100,
    this.dailyTotal = 2000,
    this.trustedProxyHops = 0,
  });

  /// xAI's recommended chat model at the time of writing (docs.x.ai/docs/models).
  static const String defaultModel = 'grok-4.7';

  /// Current Grok models always reason and bill the reasoning tokens; a short
  /// pep talk does not need deep thought, so keep it cheap and quick.
  static const String defaultReasoningEffort = 'low';

  /// Secret xAI key. Never log or print it.
  final String apiKey;
  final String model;

  /// Sent as `reasoning_effort`, or left out of the request when null.
  final String? reasoningEffort;
  final int port;

  /// When set, every coach request must carry the same value in X-App-Token.
  final String? appToken;
  final int ratePerMinute;
  final int dailyPerClient;
  final int dailyTotal;

  /// How many reverse proxies in front of the server append to
  /// X-Forwarded-For. 0 means use the socket address.
  final int trustedProxyHops;

  bool get trustProxy => trustedProxyHops > 0;

  /// Builds a config from [env] (normally `Platform.environment`).
  ///
  /// Throws [ConfigException] with a message that is safe to print.
  factory CoachConfig.fromEnvironment(Map<String, String> env) {
    final apiKey = env['XAI_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      throw ConfigException(
          'XAI_API_KEY is not set. Pass the xAI API key as an environment '
          'variable (on Cloud Run, from Secret Manager).');
    }

    final model = _string(env, 'GROK_MODEL') ?? defaultModel;
    final token = _string(env, 'APP_TOKEN');

    final effortRaw = env['GROK_REASONING_EFFORT'];
    final String? effort;
    if (effortRaw == null) {
      effort = defaultReasoningEffort;
    } else {
      final value = effortRaw.trim().toLowerCase();
      effort = (value.isEmpty || value == 'omit') ? null : value;
    }

    return CoachConfig(
      apiKey: apiKey,
      model: model,
      reasoningEffort: effort,
      port: _int(env, 'PORT', 8080, min: 1, max: 65535),
      appToken: token,
      ratePerMinute: _int(env, 'RATE_LIMIT_PER_MINUTE', 10, min: 1),
      dailyPerClient: _int(env, 'DAILY_LIMIT_PER_CLIENT', 100, min: 1),
      dailyTotal: _int(env, 'DAILY_LIMIT_TOTAL', 2000, min: 1),
      trustedProxyHops: _proxyHops(env['TRUST_PROXY']),
    );
  }

  static String? _string(Map<String, String> env, String name) {
    final value = env[name]?.trim() ?? '';
    return value.isEmpty ? null : value;
  }

  static int _int(Map<String, String> env, String name, int fallback,
      {required int min, int? max}) {
    final raw = env[name]?.trim() ?? '';
    if (raw.isEmpty) return fallback;
    final value = int.tryParse(raw);
    if (value == null || value < min || (max != null && value > max)) {
      final range = max == null ? 'at least $min' : 'between $min and $max';
      throw ConfigException('$name must be a whole number $range, got "$raw".');
    }
    return value;
  }

  static int _proxyHops(String? raw) {
    final value = raw?.trim().toLowerCase() ?? '';
    if (value.isEmpty || value == 'false' || value == 'no') return 0;
    if (value == 'true' || value == 'yes') return 1;
    final hops = int.tryParse(value);
    if (hops == null || hops < 0 || hops > 10) {
      throw ConfigException(
          'TRUST_PROXY must be true, false or a number of proxy hops (0-10), '
          'got "$raw".');
    }
    return hops;
  }
}
