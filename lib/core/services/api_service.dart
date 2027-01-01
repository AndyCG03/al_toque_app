import 'package:dio/dio.dart';
import 'package:tasas_eltoque/core/config.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';

class ApiException implements Exception {
  final String mensaje;

  const ApiException(this.mensaje);

  @override
  String toString() => mensaje;
}

const _sinConexion = ApiException('Sin conexión. Revisa tu internet.');

/// Cliente del backend de alTOQUE. Devuelve el JSON sin procesar para poder
/// guardarlo en caché tal cual.
class ApiService {
  Dio? _dio;

  Future<String> tasas() => _get('/v2/tasas');

  Future<String> historico() => _get('/v2/historico');

  Future<String> formales() => _get('/v2/tasas-formales');

  Future<String> _get(String path) async {
    final base = AppConfig.baseUrl;
    final key = AppConfig.apiKey;
    if (base.isEmpty || key.isEmpty) {
      throw const ApiException('La app no está configurada.');
    }

    // Primero la pila HTTP de Android, que respeta proxy y VPN del sistema.
    final nativo = await WidgetService.nativeFetch('$base$path', key);
    final estado = nativo?['statusCode'] as int? ?? 0;
    if (estado >= 200 && estado < 300) return nativo!['body'] as String;
    if (estado > 0) throw _porEstado(estado);

    final dio = _dio ??= Dio(
      BaseOptions(
        baseUrl: base,
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        headers: {'Accept': 'application/json', 'x-api-key': key},
      ),
    );
    try {
      final response = await dio.get<String>(
        path,
        options: Options(responseType: ResponseType.plain),
      );
      return response.data ?? '';
    } on DioException catch (e) {
      final codigo = e.response?.statusCode;
      throw codigo == null ? _sinConexion : _porEstado(codigo);
    }
  }

  ApiException _porEstado(int codigo) => switch (codigo) {
        401 => const ApiException('La app necesita actualizarse.'),
        429 => const ApiException('Demasiadas consultas. Espera un momento.'),
        502 || 503 => const ApiException('elTOQUE no responde ahora mismo.'),
        _ => ApiException('El servidor falló ($codigo). Intenta más tarde.'),
      };
}
