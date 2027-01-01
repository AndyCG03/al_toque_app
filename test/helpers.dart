import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Almacenamiento en memoria: el disco real no avanza con el reloj simulado
/// de las pruebas de pantalla.
class AlmacenEnMemoria extends LocalStorageService {
  final datos = <String, Object?>{};

  @override
  Future<void> init() async {}

  @override
  T? leer<T>(String clave) => datos[clave] as T?;

  @override
  Future<void> guardar(String clave, Object? valor) async =>
      datos[clave] = valor;

  @override
  Future<void> borrar(Iterable<String> claves) async =>
      claves.toList().forEach(datos.remove);
}

/// Responde al canal de Android como un teléfono sin widgets.
void simularAndroid(WidgetTester tester) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('com.example.app/widget'),
    (call) async => null,
  );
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
