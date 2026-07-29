// lib/core/services/local_storage_service.dart
import 'package:hive/hive.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';

class LocalStorageService {
  static const String _boxName = 'cached_rates';
  static const String _latestKey = 'latest_rate';
  static const String _previousKey = 'previous_rate';

  late Box<RateModel> _box;
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;
    _box = await Hive.openBox<RateModel>(_boxName);
    _isInitialized = true;
  }

  // Guardar tasas actuales
  Future<void> saveRates(RateModel model) async {
    await _ensureInitialized();
    await _box.put(_latestKey, model);
  }

  // Obtener tasas guardadas
  RateModel? getLocalRates() {
    try {
      _ensureInitializedSync();
      return _box.get(_latestKey);
    } catch (e) {
      return null;
    }
  }

  // Guardar tasas anteriores
  Future<void> savePreviousRates(RateModel model) async {
    await _ensureInitialized();
    await _box.put(_previousKey, model);
  }

  // Obtener tasas anteriores
  RateModel? getPreviousRates() {
    try {
      _ensureInitializedSync();
      return _box.get(_previousKey);
    } catch (e) {
      return null;
    }
  }

  // Limpiar caché
  Future<void> clearCache() async {
    await _ensureInitialized();
    await _box.delete(_latestKey);
    await _box.delete(_previousKey);
  }

  // Verificar si hay datos en caché
  bool hasCache() {
    try {
      _ensureInitializedSync();
      return _box.containsKey(_latestKey);
    } catch (e) {
      return false;
    }
  }

  // Métodos de inicialización seguros
  Future<void> _ensureInitialized() async {
    if (!_isInitialized) {
      await init();
    }
  }

  void _ensureInitializedSync() {
    if (!_isInitialized) {
      throw Exception('LocalStorageService no inicializado. Llama a init() primero.');
    }
  }
}