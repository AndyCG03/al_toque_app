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

  Future<void> refresh() => fetchRates(force: true);

  Future<void> fetchRates({bool force = false}) async {
    final cached = _localStorage.getLocalRates();

    if (!force && cached != null) {
      final elapsed = DateTime.now().difference(cached.fetchedAt);
      if (elapsed < _minFetchInterval) {
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          isUnchanged: true,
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
      final data = await _apiService.fetchRates();

      final isSameSnapshot = cached != null &&
          data.date == cached.date &&
          data.hour == cached.hour &&
          data.minutes == cached.minutes;

      if (cached != null) {
        await _localStorage.savePreviousRates(cached);
      }
      await _localStorage.saveRates(data);
      emit(RatesLoaded(
        data: data,
        isFromCache: false,
        isUnchanged: isSameSnapshot,
        previousRates: _localStorage.getPreviousRates(),
      ));
    } on ApiException catch (e) {
      if (cached != null) {
        // Cualquier error con caché disponible → mostrar datos guardados
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          isUnchanged: true,
          previousRates: _localStorage.getPreviousRates(),
        ));
      } else {
        emit(RatesError(message: e.message));
      }
    } catch (e) {
      if (cached != null) {
        emit(RatesLoaded(
          data: cached,
          isFromCache: true,
          isUnchanged: true,
          previousRates: _localStorage.getPreviousRates(),
        ));
      } else {
        emit(RatesError(
          message: 'No se pudo obtener la información, revise su conexión.',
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
}
