import 'package:flutter/services.dart';

/// Puente con el código Android: widgets y peticiones HTTP nativas.
/// Fuera de Android (o en pruebas) todos los métodos fallan en silencio.
class WidgetService {
  static const _channel = MethodChannel('com.example.app/widget');

  static Future<Map?> nativeFetch(String url, String apiKey) async {
    try {
      return await _channel.invokeMethod<Map>('nativeFetch', {
        'url': url,
        'apiKey': apiKey,
      });
    } catch (_) {
      return null;
    }
  }

  /// Envía a los widgets los datos, el orden de monedas y el tema.
  static Future<void> sync({
    String? snapshot,
    int? snapshotAt,
    required List<String> favoritas,
    required String tema,
    required String apiKey,
    required String baseUrl,
  }) async {
    try {
      await _channel.invokeMethod('syncWidget', {
        'snapshot': snapshot,
        'snapshot_at': snapshotAt,
        'favoritas': favoritas.join(','),
        'tema': tema,
        'api_key': apiKey,
        'base_url': baseUrl,
      });
    } catch (_) {}
  }

  /// Datos que un widget haya descargado por su cuenta.
  static Future<({String json, int at})?> snapshot() async {
    try {
      final data = await _channel.invokeMethod<Map>('getWidgetSnapshot');
      final json = data?['json'] as String?;
      if (json == null || json.isEmpty) return null;
      return (json: json, at: (data!['at'] as num).toInt());
    } catch (_) {
      return null;
    }
  }

  static Future<bool> puedeFijar() async {
    try {
      return await _channel.invokeMethod<bool>('canPinWidget') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Pide al lanzador añadir un widget a la pantalla de inicio.
  static Future<bool> fijar({required bool compacto}) async {
    try {
      return await _channel.invokeMethod<bool>('pinWidget', {
            'compacto': compacto,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
