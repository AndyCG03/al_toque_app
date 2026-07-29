// lib/core/models/rate_model.dart
import 'package:hive/hive.dart';

part 'rate_model.g.dart';

@HiveType(typeId: 0)
class RateModel extends HiveObject {
  @HiveField(0)
  late Map<String, double> tasas;

  @HiveField(1)
  late String date;

  @HiveField(2)
  late int hour;

  @HiveField(3)
  late int minutes;

  @HiveField(4)
  late int seconds;

  @HiveField(5)
  late DateTime fetchedAt; // timestamp de cuando se guardó localmente

  /// Tendencia del ÚLTIMO MOVIMIENTO REAL de cada moneda, calculada en el
  /// backend ignorando lecturas repetidas/estables. Cada valor es un map:
  /// { direccion: 'subida'|'bajada'|'estable', diferencia: number, valor_anterior: number }.
  /// Ausente en snapshots viejos en caché (compatibilidad).
  @HiveField(6)
  Map<String, dynamic>? tendencias;

  RateModel();

  factory RateModel.fromJson(Map<String, dynamic> json) {
    final model = RateModel();
    final rawTasas = json['tasas'] as Map<String, dynamic>;
    model.tasas = rawTasas.map((key, value) {
      final normalizedKey = key == 'ECU' ? 'EUR' : key;
      return MapEntry(normalizedKey, (value as num).toDouble());
    });

    final rawTendencias = json['tendencias'];
    if (rawTendencias is Map) {
      model.tendencias = rawTendencias.map((key, value) {
        final normalizedKey = key == 'ECU' ? 'EUR' : key as String;
        return MapEntry(normalizedKey, value);
      });
    }

    final fechaStr = json['fecha'] as String?;
    if (fechaStr != null) {
      final fecha = DateTime.parse(fechaStr);
      model.date = '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';
      model.hour = fecha.hour;
      model.minutes = fecha.minute;
      model.seconds = fecha.second;
    } else {
      model.date = json['date'] as String? ?? '';
      model.hour = json['hour'] as int? ?? 0;
      model.minutes = json['minutes'] as int? ?? 0;
      model.seconds = json['seconds'] as int? ?? 0;
    }
    model.fetchedAt = DateTime.now();
    return model;
  }

  /// Hora formateada de la respuesta de la API
  String get timeFormatted {
    final h = hour.toString().padLeft(2, '0');
    final m = minutes.toString().padLeft(2, '0');
    final s = seconds.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  /// Verifica si los datos tienen menos de N horas
  bool isStale({int maxHours = 6}) {
    return DateTime.now().difference(fetchedAt).inHours >= maxHours;
  }
}