import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  final LocalStorageService _storage;

  ThemeCubit(this._storage) : super(_leer(_storage));

  static ThemeMode _leer(LocalStorageService storage) =>
      ThemeMode.values.asNameMap()[storage.leer<String>('tema')] ??
      ThemeMode.system;

  void elegir(ThemeMode modo) {
    _storage.guardar('tema', modo.name);
    emit(modo);
  }
}
