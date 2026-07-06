// lib/core/cubit/rates_cubit.dart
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

  RatesCubit({
    required ApiService apiService,
    required LocalStorageService localStorage,
  })  : _apiService = apiService,
        _localStorage = localStorage,
        super(RatesInitial());

  Future<void> fetchRates() async {
    final cached = _localStorage.getLocalRates();
    emit(RatesLoading(cachedData: cached));

    try {
      final data = await _apiService.fetchRates();
      // Guardar tasas anteriores antes de sobrescribir
      if (cached != null) {
        await _localStorage.savePreviousRates(cached);
      }
      await _localStorage.saveRates(data);
      final previous = _localStorage.getPreviousRates();
      emit(RatesLoaded(data: data, isFromCache: false, previousRates: previous));
    } on ApiException catch (e) {
      if (cached != null) {
        emit(RatesError(message: e.message, cachedData: cached));
      } else {
        emit(RatesError(message: e.message));
      }
    } catch (e) {
      if (cached != null) {
        emit(RatesError(message: 'No se pudo conectar con la API', cachedData: cached));
      } else {
        emit(RatesError(message: 'No se pudo conectar con la API'));
      }
    }
  }

  void loadFromCache() {
    final cached = _localStorage.getLocalRates();
    if (cached != null) {
      emit(RatesLoaded(data: cached, isFromCache: true));
    } else {
      emit(RatesError(
        message:
        'No hay datos en caché. Conecta a internet para descargar las tasas o activa un VPN.',
      ));
    }
  }
}
