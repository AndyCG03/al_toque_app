import 'package:flutter/services.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

class WidgetService {
  static const _channel = MethodChannel('com.example.app/widget');
  static void Function()? onRefresh;
  static bool _initialized = false;

  static void init() {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'refresh') {
        onRefresh?.call();
      }
    });
  }

  static Future<void> pushConfig({required String apiKey, required String baseUrl}) async {
    try {
      await _channel.invokeMethod('pushWidgetConfig', {
        'api_key': apiKey,
        'base_url': baseUrl,
      });
    } catch (_) {}
  }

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

  static Future<void> forceWidgetUpdate() async {
    try {
      await _channel.invokeMethod('triggerWidgetUpdate');
    } catch (_) {}
  }

  static Future<void> setWidgetColor(String color) async {
    try {
      await _channel.invokeMethod('setWidgetColor', {'color': color});
    } catch (_) {}
  }

  static Future<void> updateWidget(RateModel rates, {required bool isDark, String apiKey = ''}) async {
    await updateWidgetWithConfig(
      rates,
      isDark: isDark,
      apiKey: apiKey,
      baseUrl: '',
    );
  }

  static String _encodeTrend(dynamic tendencia) {
    if (tendencia is! Map) return '';
    final dir = tendencia['direccion'] as String?;
    final dif = tendencia['diferencia'];
    if (dir == null || dir.isEmpty || dif == null) return '';
    return '$dir|${(dif as num).toStringAsFixed(2)}';
  }

  static Future<void> updateWidgetWithConfig(
      RateModel rates, {
        required bool isDark,
        String apiKey = '',
        String baseUrl = '',
      }) async {
    try {
      await _channel.invokeMethod('updateWidget', {
        'usd': rates.tasas['USD']?.toStringAsFixed(2) ?? '...',
        'eur': rates.tasas['EUR']?.toStringAsFixed(2) ?? '...',
        'mlc': rates.tasas['MLC']?.toStringAsFixed(2) ?? '...',
        'trend_USD': _encodeTrend(rates.tendencias?['USD']),
        'trend_EUR': _encodeTrend(rates.tendencias?['EUR']),
        'trend_MLC': _encodeTrend(rates.tendencias?['MLC']),
        'is_dark': isDark,
        'fecha': rates.date,
        'hora': rates.hour,
        'minutos': rates.minutes,
        if (apiKey.isNotEmpty) 'api_key': apiKey,
        if (baseUrl.isNotEmpty) 'base_url': baseUrl,
      });
    } catch (_) {}
  }

  static Future<void> importWidgetData(LocalStorageService storage) async {
    try {
      final data = await _channel.invokeMethod<Map>('getWidgetRates');
      if (data == null || data.isEmpty) return;

      final widgetTime = DateTime.fromMillisecondsSinceEpoch(
        (data['timestamp'] as num).toInt(),
      );
      if (widgetTime.millisecondsSinceEpoch == 0) return;

      final cached = storage.getLocalRates();
      if (cached != null && !widgetTime.isAfter(cached.fetchedAt)) return;

      final model = RateModel()
        ..tasas = {
          'USD': double.parse(data['usd'] as String),
          'EUR': double.parse(data['eur'] as String),
          'MLC': double.parse(data['mlc'] as String),
        }
        ..fetchedAt = widgetTime;

      final tendencias = <String, dynamic>{};
      for (final currency in ['USD', 'EUR', 'MLC']) {
        final raw = data['trend_$currency'] as String?;
        if (raw != null && raw.isNotEmpty) {
          final parts = raw.split('|');
          if (parts.length == 2 && parts[0].isNotEmpty) {
            tendencias[currency] = {
              'direccion': parts[0],
              'diferencia': double.tryParse(parts[1]) ?? 0,
            };
          }
        }
      }
      if (tendencias.isNotEmpty) model.tendencias = tendencias;

      if (data['fecha'] != null) {
        model.date = data['fecha'] as String;
        model.hour = (data['hora'] as num).toInt();
        model.minutes = (data['minutos'] as num).toInt();
        model.seconds = 0;
      } else {
        model.date =
        '${widgetTime.year}-${widgetTime.month.toString().padLeft(2, '0')}-${widgetTime.day.toString().padLeft(2, '0')}';
        model.hour = widgetTime.hour;
        model.minutes = widgetTime.minute;
        model.seconds = widgetTime.second;
      }

      await storage.saveRates(model);
    } catch (_) {}
  }
}