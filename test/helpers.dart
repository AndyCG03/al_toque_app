import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

String fixture(String nombre) =>
    File('test/fixtures/$nombre.json').readAsStringSync();

/// Responde con capturas reales de la API, sin red.
class ApiFalsa extends ApiService {
  final String? error;

  ApiFalsa({this.error});

  Future<String> _o(String nombre) async {
    if (error != null) throw ApiException(error!);
    return fixture(nombre);
  }

  @override
  Future<String> tasas() => _o('tasas');

  @override
  Future<String> historico() => _o('historico');

  @override
  Future<String> formales() => _o('formales');
}

Future<LocalStorageService> almacenDePrueba() async {
  final dir = Directory.systemTemp.createTempSync('altoque_test');
  Hive.init(dir.path);
  final storage = LocalStorageService();
  await storage.init();
  addTearDown(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });
  return storage;
}

/// Sin esto los tests miden con una fuente de cuadros y no detectan desbordes.
Future<void> cargarFuentes() async {
  final manrope = FontLoader('Manrope');
  for (final peso in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    manrope.addFont(
      File('assets/fonts/Manrope-$peso.ttf')
          .readAsBytes()
          .then((b) => ByteData.sublistView(b)),
    );
  }
  await manrope.load();
}
