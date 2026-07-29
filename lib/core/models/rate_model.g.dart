// GENERATED CODE - DO NOT MODIFY BY HAND
// lib/core/models/rate_model.g.dart
// Actualizado a mano para el nuevo campo `tendencias` (HiveField 6).
// Regenera con build_runner cuando puedas para mantenerlo en sync.

part of 'rate_model.dart';

class RateModelAdapter extends TypeAdapter<RateModel> {
  @override
  final int typeId = 0;

  @override
  RateModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{};

    for (var i = 0; i < numOfFields; i++) {
      final fieldNum = reader.readByte();
      final value = reader.read();
      fields[fieldNum] = value;
    }

    return RateModel()
      ..tasas = (fields[0] as Map).map(
            (dynamic k, dynamic v) =>
            MapEntry(k as String, (v as num).toDouble()),
      )
      ..date = fields[1] as String
      ..hour = fields[2] as int
      ..minutes = fields[3] as int
      ..seconds = fields[4] as int
      ..fetchedAt = fields[5] as DateTime
    // Campo nuevo: los registros viejos en caché no lo tienen (fields[6]
    // será null), por eso se maneja como opcional.
      ..tendencias = (fields[6] as Map?)?.map(
            (dynamic k, dynamic v) => MapEntry(k as String, v),
      );
  }


  @override
  void write(BinaryWriter writer, RateModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.tasas)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.hour)
      ..writeByte(3)
      ..write(obj.minutes)
      ..writeByte(4)
      ..write(obj.seconds)
      ..writeByte(5)
      ..write(obj.fetchedAt)
      ..writeByte(6)
      ..write(obj.tendencias);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) {
    if (other.runtimeType != runtimeType) return false;
    return typeId == (other as TypeAdapter).typeId;
  }
}