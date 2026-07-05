import 'package:flutter/services.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';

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
}
