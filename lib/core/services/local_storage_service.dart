import 'package:hive/hive.dart';

/// Caché y preferencias. Las respuestas de la API se guardan como texto JSON.
class LocalStorageService {
  static const _caja = 'altoque_v2';
  static const _cajaTemaV1 = 'theme_prefs';

  late Box _box;

  Future<void> init() async {
    _box = await Hive.openBox(_caja);
    await _migrarTema();
  }

  /// Quien venía de la v1 conserva su modo claro u oscuro.
  Future<void> _migrarTema() async {
    if (_box.containsKey('tema') || !await Hive.boxExists(_cajaTemaV1)) return;
    final anterior = await Hive.openBox(_cajaTemaV1);
    final oscuro = anterior.get('is_dark_mode');
    if (oscuro is bool) await _box.put('tema', oscuro ? 'dark' : 'light');
    await anterior.close();
  }

  T? leer<T>(String clave) => _box.get(clave) as T?;

  Future<void> guardar(String clave, Object? valor) => _box.put(clave, valor);

  Future<void> borrar(Iterable<String> claves) => _box.deleteAll(claves);
}
