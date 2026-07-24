import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException({
    required this.statusCode,
    required this.message,
  });

  @override
  String toString() => 'ApiException [$statusCode]: $message';
}

class HistoricalPoint {
  final DateTime fecha;
  final double valor;

  HistoricalPoint({
    required this.fecha,
    required this.valor,
  });

  factory HistoricalPoint.fromJson(Map<String, dynamic> json) {
    return HistoricalPoint(
      fecha: DateTime.parse(json['fecha'] as String),
      valor: (json['valor'] as num).toDouble(),
    );
  }
}

class VariacionResponse {
  final String moneda;
  final double valorInicial;
  final double valorFinal;
  final double variacionAbsoluta;
  final double variacionPorcentual;

  VariacionResponse({
    required this.moneda,
    required this.valorInicial,
    required this.valorFinal,
    required this.variacionAbsoluta,
    required this.variacionPorcentual,
  });

  factory VariacionResponse.fromJson(Map<String, dynamic> json) {
    return VariacionResponse(
      moneda: json['moneda'] as String,
      valorInicial: (json['valor_inicial'] as num).toDouble(),
      valorFinal: (json['valor_final'] as num).toDouble(),
      variacionAbsoluta: (json['variacion_absoluta'] as num).toDouble(),
      variacionPorcentual: (json['variacion_porcentual'] as num).toDouble(),
    );
  }

  factory VariacionResponse.fromJsonNullable(Map<String, dynamic>? json) {
    return VariacionResponse(
      moneda: json?['moneda'] as String? ?? '',
      valorInicial: (json?['valor_inicial'] as num?)?.toDouble() ?? 0,
      valorFinal: (json?['valor_final'] as num?)?.toDouble() ?? 0,
      variacionAbsoluta: (json?['variacion_absoluta'] as num?)?.toDouble() ?? 0,
      variacionPorcentual: (json?['variacion_porcentual'] as num?)?.toDouble() ?? 0,
    );
  }
}

class HistoricalResponse {
  final List<HistoricalPoint> points;
  final VariacionResponse? variation;

  HistoricalResponse({
    required this.points,
    this.variation,
  });
}

class ApiService {
  late final Dio _dio;

  ApiService() {
    final baseUrl = _readEnv('API_BASE_URL');
    final apiKey = _readEnv('API_KEY');

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'x-api-key': apiKey,
        },
      ),
    );
  }

  /// Lee la última tasa guardada en la BD (no consulta a elTOQUE en vivo).
  Future<RateModel> fetchRates() async {
    try {
      final response = await _dio.get('/tasas');
      return RateModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  /// Histórico con variación en una sola llamada.
  /// El API filtra puntos duplicados (solo_cambios=true) server-side.
  Future<HistoricalResponse> fetchHistorical({
    required String moneda,
    required DateTime desde,
    required DateTime hasta,
  }) async {
    try {
      final response = await _dio.get(
        '/tasas/historial',
        queryParameters: {
          'moneda': moneda,
          'desde': _formatDateOnly(desde),
          'hasta': _formatDateOnly(hasta),
          'solo_cambios': 'true',
          'incluir_variacion': 'true',
        },
      );

      final body = response.data as Map<String, dynamic>;
      final datosList = (body['datos'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final points = datosList.map(HistoricalPoint.fromJson).toList();

      final VariacionResponse? variation;
      if (body['variacion'] is Map<String, dynamic>) {
        variation = VariacionResponse.fromJsonNullable(
          body['variacion'] as Map<String, dynamic>?,
        );
      } else {
        variation = null;
      }

      return HistoricalResponse(points: points, variation: variation);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  String _readEnv(String key) {
    try {
      final value = dotenv.get(key);
      if (value.trim().isEmpty) {
        throw Exception('$key vacío');
      }
      return value.trim();
    } catch (_) {
      throw Exception(
        'Falta configurar $key en .env. Revisa API_BASE_URL y API_KEY.',
      );
    }
  }

  String _formatDateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Exception _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          statusCode: 0,
          message: 'Tiempo de espera agotado. Revise su conexión.',
        );
      case DioExceptionType.connectionError:
        return ApiException(
          statusCode: 0,
          message: 'No se pudo obtener la información, revise su conexión.',
        );
      case DioExceptionType.badResponse:
        return _mapStatusCode(e.response?.statusCode ?? 0);
      default:
        return ApiException(
          statusCode: e.response?.statusCode ?? 0,
          message: 'No se pudo obtener la información, revise su conexión.',
        );
    }
  }

  Exception _mapStatusCode(int code) {
    switch (code) {
      case 400:
        return ApiException(
          statusCode: 400,
          message: 'Aún no hay datos disponibles. Intente más tarde.',
        );
      case 401:
        return ApiException(
          statusCode: 401,
          message: 'Error de autenticación. Contacte al soporte.',
        );
      case 429:
        return ApiException(
          statusCode: 429,
          message: 'Demasiadas solicitudes. Espere un momento y vuelva a intentar.',
        );
      case 502:
        return ApiException(
          statusCode: 502,
          message: 'elTOQUE no está disponible ahora. Mostrando datos guardados.',
        );
      default:
        if (code >= 500) {
          return ApiException(
            statusCode: code,
            message: 'Error del servidor ($code). Intente más tarde.',
          );
        }
        return ApiException(
          statusCode: code,
          message: 'No se pudo obtener la información, revise su conexión.',
        );
    }
  }
}
