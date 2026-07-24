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

  Future<RateModel> fetchRates({DateTime? dateFrom, DateTime? dateTo}) async {
    try {
      final queryParams = <String, String>{};
      if (dateFrom != null) {
        queryParams['date_from'] = _formatQueryDate(dateFrom);
      }
      if (dateTo != null) {
        queryParams['date_to'] = _formatQueryDate(dateTo);
      }

      final response = await _dio.get(
        '/tasas',
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      return RateModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<List<HistoricalPoint>> fetchHistoricalRates({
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
        },
      );

      final data = response.data as List<dynamic>;
      return data
          .cast<Map<String, dynamic>>()
          .map(HistoricalPoint.fromJson)
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<VariacionResponse> fetchVariation({
    required String moneda,
    required DateTime desde,
    required DateTime hasta,
  }) async {
    try {
      final response = await _dio.get(
        '/tasas/variacion',
        queryParameters: {
          'moneda': moneda,
          'desde': _formatDateOnly(desde),
          'hasta': _formatDateOnly(hasta),
        },
      );
      return VariacionResponse.fromJson(response.data as Map<String, dynamic>);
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

  String _formatQueryDate(DateTime date) {
    return date.toIso8601String();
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
        final code = e.response?.statusCode ?? 0;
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
      default:
        return ApiException(
          statusCode: e.response?.statusCode ?? 0,
          message: 'No se pudo obtener la información, revise su conexión.',
        );
    }
  }
}
