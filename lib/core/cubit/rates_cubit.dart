import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

abstract class RatesState {}

class RatesInitial extends RatesState {}

class RatesLoading extends RatesState {
  final RateModel? cachedData;
  RatesLoading({this.cachedData});
}

class RatesLoaded extends RatesState {
  final RateModel data;
  final bool isFromCache;
  final RateModel? previousRates;
  RatesLoaded({required this.data, this.isFromCache = false, this.previousRates});
}

class RatesError extends RatesState {
  final String message;
  final RateModel? cachedData;
  RatesError({required this.message, this.cachedData});
}

class RatesCubit extends Cubit<RatesState> {
  final ApiService _apiService;
  final LocalStorageService _localStorage;

  DateTime? _lastFetchTime;

  RatesCubit({
    required ApiService apiService,
    required LocalStorageService localStorage,
  })  : _apiService = apiService,
        _localStorage = localStorage,
        super(RatesInitial());

  Future<void> fetchRates({bool force = false}) async {
    final cached = _localStorage.getLocalRates();

    // Saltar fetch si hay caché reciente (< 2 min) para evitar duplicar llamadas
    if (!force && cached != null && _lastFetchTime != null) {
      final elapsed = DateTime.now().difference(_lastFetchTime!);
      if (elapsed.inSeconds < 120) {
        emit(RatesLoaded(data: cached, isFromCache: true, previousRates: _localStorage.getPreviousRates()));
        return;
      }
    }

    emit(RatesLoading(cachedData: cached));

    try {
      final data = await _fetchWithRetry(cached: cached);
      final previous = _localStorage.getPreviousRates();
      await _localStorage.saveRates(data);
      _lastFetchTime = DateTime.now();
      emit(RatesLoaded(data: data, isFromCache: false, previousRates: previous));
    } on ApiException catch (e) {
      if (cached != null) {
        emit(RatesError(message: e.message, cachedData: cached));
      } else {
        emit(RatesError(message: e.message));
      }
    } catch (e) {
      if (cached != null) {
        emit(RatesError(message: 'No se pudo obtener la información, revise su conexión.', cachedData: cached));
      } else {
        emit(RatesError(message: 'No se pudo obtener la información, revise su conexión.'));
      }
    }
  }

  Future<RateModel> _fetchWithRetry({required RateModel? cached}) async {
    const maxRetries = 1;
    var previousRates = cached;
    for (int attempt = 0; attempt <= maxRetries; attempt++) {
      try {
        final data = await _apiService.fetchRates();
        if (previousRates != null) {
          await _localStorage.savePreviousRates(previousRates);
        }
        return data;
      } on ApiException {
        if (attempt < maxRetries) {
          await Future.delayed(const Duration(milliseconds: 1500));
          previousRates = _localStorage.getLocalRates();
          continue;
        }
        rethrow;
      }
    }
    throw ApiException(statusCode: 0, message: 'No se pudo obtener la información, revise su conexión.');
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
