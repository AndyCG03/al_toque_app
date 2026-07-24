import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

abstract class RatesState {}

class RatesInitial extends RatesState {}

class RatesLoading extends RatesState {}

class RatesLoaded extends RatesState {
  final RateModel data;
  final bool isFromCache;
  final bool isRefreshing;
  final bool isUnchanged;
  final RateModel? previousRates;
  RatesLoaded({
    required this.data,
    this.isFromCache = false,
    this.isRefreshing = false,
    this.isUnchanged = false,
    this.previousRates,
  });
}

class RatesError extends RatesState {
  final String message;
  final RateModel? cachedData;
  RatesError({required this.message, this.cachedData});
}

/// Tiempo mínimo entre fetchs al servidor (2 minutos).
const _minFetchInterval = Duration(seconds: 120);

class RatesCubit extends Cubit<RatesState> {
  final ApiService _apiService;
  final LocalStorageService _localStorage;

  RatesCubit({
    required ApiService apiService,
    required LocalStorageService localStorage,
  })  : _apiService = apiService,
        _localStorage = localStorage,
        super(RatesInitial());

  /// Pull-to-refresh: fuerza consulta en vivo a elTOQUE.
  Future<void> refresh() => fetchRates(force: true);

  Future<void> fetchRates({bool force = false}) async {
    final cached = _localStorage.getLocalRates();

    // Saltar si el caché es reciente (< 2 min) y no es forzado
    if (!force && cached != null) {
      final elapsed = DateTime.now().difference(cached.fetchedAt);
      if (elapsed < _minFetchInterval) {
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          previousRates: _localStorage.getPreviousRates(),
        ));
        return;
      }
    }

    if (cached != null) {
      emit(RatesLoaded(
        data: cached,
        isFromCache: true,
        isRefreshing: true,
        previousRates: _localStorage.getPreviousRates(),
      ));
    } else {
      emit(RatesLoading());
    }

    try {
      // Siempre consulta /tasas (lectura de la BD local del API).
      // force=true solo salta el caché de 2 min para refrescar el timestamp.
      final data = await _apiService.fetchRates();

      final isUnchanged = cached != null && _ratesEqual(cached, data);
      if (cached != null) {
        await _localStorage.savePreviousRates(cached);
      }
      await _localStorage.saveRates(data);
      emit(RatesLoaded(
        data: data,
        isFromCache: false,
        isUnchanged: isUnchanged,
        previousRates: _localStorage.getPreviousRates(),
      ));
    } on ApiException catch (e) {
      if (cached == null) {
        emit(RatesError(message: e.message));
      } else if (force) {
        emit(RatesError(message: e.message, cachedData: cached));
      } else {
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          previousRates: _localStorage.getPreviousRates(),
        ));
      }
    } catch (e) {
      if (cached == null) {
        emit(RatesError(
          message: 'No se pudo obtener la información, revise su conexión.',
        ));
      } else if (force) {
        emit(RatesError(
          message: 'No se pudo obtener la información, revise su conexión.',
          cachedData: cached,
        ));
      } else {
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          previousRates: _localStorage.getPreviousRates(),
        ));
      }
    }
  }

  void loadFromCache() {
    final cached = _localStorage.getLocalRates();
    if (cached != null) {
      emit(RatesLoaded(data: cached, isFromCache: true));
    } else {
      emit(RatesError(
        message: 'No hay datos en caché. Conecte a internet para descargar las tasas.',
      ));
    }
  }

  bool _ratesEqual(RateModel a, RateModel b) {
    if (a.tasas.length != b.tasas.length) return false;
    for (final key in a.tasas.keys) {
      if ((a.tasas[key]! - (b.tasas[key] ?? 0)).abs() > 0.0001) return false;
    }
    return true;
  }
}
