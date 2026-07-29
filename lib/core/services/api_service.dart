import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final bool isConnectionError;

  ApiException({
    required this.statusCode,
    required this.message,
    this.isConnectionError = false,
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
    if (json == null) {
      return VariacionResponse(
        moneda: '',
        valorInicial: 0,
        valorFinal: 0,
        variacionAbsoluta: 0,
        variacionPorcentual: 0,
      );
    }
    return VariacionResponse(
      moneda: json['moneda'] as String? ?? '',
      valorInicial: (json['valor_inicial'] as num?)?.toDouble() ?? 0,
      valorFinal: (json['valor_final'] as num?)?.toDouble() ?? 0,
      variacionAbsoluta: (json['variacion_absoluta'] as num?)?.toDouble() ?? 0,
      variacionPorcentual: (json['variacion_porcentual'] as num?)?.toDouble() ?? 0,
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
  late final String _baseUrl;
  late final String _apiKey;

  ApiService() {
    _baseUrl = _readEnv('API_BASE_URL');
    _apiKey = _readEnv('API_KEY');

    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'x-api-key': _apiKey,
        },
      ),
    );
  }

  Future<dynamic> _nativeGet(String path, {Map<String, String>? params}) async {
    try {
      final buffer = StringBuffer('$_baseUrl$path');
      if (params != null && params.isNotEmpty) {
        buffer.write('?');
        buffer.write(params.entries.map((e) {
          final encodedKey = Uri.encodeQueryComponent(e.key);
          final encodedValue = Uri.encodeQueryComponent(e.value);
          return '$encodedKey=$encodedValue';
        }).join('&'));
      }
      final url = buffer.toString();

      final result = await WidgetService.nativeFetch(url, _apiKey);
      if (result == null) return null;

      final statusCode = result['statusCode'] as int? ?? 0;
      if (statusCode < 200 || statusCode >= 300) return null;

      final body = result['body'] as String? ?? '';
      if (body.isEmpty) return null;

      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  Future<RateModel> fetchRates() async {
    try {
      // Intentar con native fetch primero
      final nativeResult = await _nativeGet('/tasas');
      if (nativeResult != null) {
        return _parseRateResponse(nativeResult);
      }

      // Fallback a Dio
      final response = await _dio.get('/tasas');
      return _parseRateResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        statusCode: 0,
        message: 'Error inesperado al obtener las tasas',
      );
    }
  }

  Future<HistoricalResponse> fetchHistorical({
    required String moneda,
    required DateTime desde,
    required DateTime hasta,
  }) async {
    try {
      final nativeResult = await _nativeGet('/tasas/historial', params: {
        'moneda': moneda,
        'desde': _formatDateOnly(desde),
        'hasta': _formatDateOnly(hasta),
        'incluir_variacion': 'true',
      });

      if (nativeResult != null) {
        return _parseHistoricalResponse(nativeResult);
      }

      final response = await _dio.get(
        '/tasas/historial',
        queryParameters: {
          'moneda': moneda,
          'desde': _formatDateOnly(desde),
          'hasta': _formatDateOnly(hasta),
          'incluir_variacion': 'true',
        },
      );
      return _parseHistoricalResponse(response.data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        statusCode: 0,
        message: 'Error al obtener el historial',
      );
    }
  }

  HistoricalResponse _parseHistoricalResponse(dynamic data) {
    try {
      if (data is! Map) {
        throw ApiException(
          statusCode: 0,
          message: 'Respuesta inesperada del servidor.',
        );
      }

      final body = data as Map<String, dynamic>;
      final datosList = (body['datos'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
      final points = datosList.map(HistoricalPoint.fromJson).toList();

      VariacionResponse? variation;
      if (body['variacion'] is Map<String, dynamic>) {
        variation = VariacionResponse.fromJsonNullable(
          body['variacion'] as Map<String, dynamic>?,
        );
      }

      return HistoricalResponse(points: points, variation: variation);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        statusCode: 0,
        message: 'Error al parsear la respuesta del historial',
      );
    }
  }

  RateModel _parseRateResponse(dynamic data) {
    try {
      if (data is! Map) {
        throw ApiException(
          statusCode: 0,
          message: 'Respuesta inesperada del servidor.',
        );
      }
      return RateModel.fromJson(data as Map<String, dynamic>);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        statusCode: 0,
        message: 'Error al parsear la respuesta de tasas',
      );
    }
  }

  String _readEnv(String key) {
    try {
      final value = dotenv.get(key);
      if (value.trim().isEmpty) {
        throw Exception('$key está vacío');
      }
      return value.trim();
    } catch (e) {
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
          message: 'No se pudo conectar al servidor. Verifica tu conexión.',
          isConnectionError: true,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          statusCode: 0,
          message: 'No se pudo conectar al servidor. Verifica tu conexión.',
          isConnectionError: true,
        );
      case DioExceptionType.badResponse:
        return _mapStatusCode(e.response?.statusCode ?? 0);
      default:
        return ApiException(
          statusCode: e.response?.statusCode ?? 0,
          message: 'Error inesperado. Intente de nuevo.',
        );
    }
  }

  Exception _mapStatusCode(int code) {
    switch (code) {
      case 400:
        return ApiException(
          statusCode: 400,
          message: 'Solicitud inválida.',
        );
      case 401:
        return ApiException(
          statusCode: 401,
          message: 'Error de autenticación. Contacte al soporte.',
        );
      case 429:
        return ApiException(
          statusCode: 429,
          message: 'Demasiadas solicitudes. Espere un momento.',
        );
      case 502:
        return ApiException(
          statusCode: 502,
          message: 'El servicio de elTOQUE no está disponible ahora.',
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
          message: 'Error inesperado. Intente de nuevo.',
        );
    }
  }
}