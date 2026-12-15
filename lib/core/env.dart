import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Values read from the bundled `.env` file (see `.env.example`).
class Env {
  static String _get(String k, [String d = '']) {
    final v = dotenv.env[k]?.trim();
    return (v == null || v.isEmpty) ? d : v;
  }

  /// e.g. `http://10.0.2.2:8000/api/v1` (no trailing slash, no `/student`).
  static String get apiBaseUrl => _get('API_BASE_URL', 'http://10.0.2.2:8000/api/v1').replaceAll(RegExp(r'/+$'), '');

  /// Student API root: `<API_BASE_URL>/student`.
  static String get studentApi => '$apiBaseUrl/student';

  /// Optional key, sent as `X-API-Key` when set.
  static String get apiKey => _get('API_KEY');

  static String get appName => _get('APP_NAME', 'Amen Bible College');
  static String get accreditation => _get('ACCREDITATION_TEXT', 'Accredited by Alpha Omega International College');
  static String get fallbackWhatsapp => _get('FALLBACK_WHATSAPP');
  static String get fallbackEmail => _get('FALLBACK_EMAIL');
}
