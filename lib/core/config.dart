import 'package:flutter_dotenv/flutter_dotenv.dart';

const String kAppName = 'alTOQUE';
const String kAppVersion = '2.0.0';

/// Configuración leída del archivo `.env` empaquetado con la app.
class AppConfig {
  static String get baseUrl =>
      _env('API_BASE_URL').replaceAll(RegExp(r'/+$'), '');

  static String get apiKey => _env('API_KEY');

  static String _env(String key) =>
      dotenv.isInitialized ? (dotenv.maybeGet(key)?.trim() ?? '') : '';
}
