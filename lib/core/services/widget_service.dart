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

  static Future<void> updateWidget(RateModel rates, {required bool isDark, String apiKey = ''}) async {
    try {
      await _channel.invokeMethod('updateWidget', {
        'usd': rates.tasas['USD']?.toStringAsFixed(2) ?? '...',
        'eur': rates.tasas['EUR']?.toStringAsFixed(2) ?? '...',
        'mlc': rates.tasas['MLC']?.toStringAsFixed(2) ?? '...',
        'is_dark': isDark,
        if (apiKey.isNotEmpty) 'api_key': apiKey,
      });
    } catch (_) {
      // Widget no instalado, ignorar silenciosamente
    }
  }

  /// Sincroniza datos del widget (refrescado independientemente) al caché Hive.
  /// Debe llamarse al iniciar la app para que las tasas que el widget obtuvo
  /// mientras la app no estaba abierta se reflejen en la caché local.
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

      final now = DateTime.now();
      final model = RateModel()
        ..tasas = {
          'USD': double.parse(data['usd'] as String),
          'EUR': double.parse(data['eur'] as String),
          'MLC': double.parse(data['mlc'] as String),
        }
        ..date = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}'
        ..hour = now.hour
        ..minutes = now.minute
        ..seconds = now.second
        ..fetchedAt = widgetTime;

      await storage.saveRates(model);
    } catch (_) {
      // Widget no disponible, ignorar
    }
  }
}
