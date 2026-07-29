import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

// ESTADOS - Lo más simple posible
abstract class RatesState {}

class RatesInitial extends RatesState {}

class RatesLoading extends RatesState {}

class RatesLoaded extends RatesState {
  final RateModel data;
  final bool fromCache;

  RatesLoaded(this.data, {this.fromCache = false});
}

class RatesError extends RatesState {
  final String message;
  final RateModel? cachedData;

  RatesError(this.message, {this.cachedData});
}

// CUBIT - Con parámetros nombrados
class RatesCubit extends Cubit<RatesState> {
  final ApiService _apiService;
  final LocalStorageService _localStorage;

  // CONSTRUCTOR CON PARÁMETROS NOMBRADOS
  RatesCubit({
    required ApiService apiService,
    required LocalStorageService localStorage,
  })  : _apiService = apiService,
        _localStorage = localStorage,
        super(RatesInitial());

  // Cargar al abrir la app - muestra caché si existe
  Future<void> loadInitial() async {
    final cached = _localStorage.getLocalRates();

    if (cached != null) {
      // Mostrar caché inmediatamente
      emit(RatesLoaded(cached, fromCache: true));
    }

    // Siempre intentar actualizar en segundo plano
    await _fetchAndUpdate();
  }

  // Refresh - SIEMPRE va al servidor y actualiza
  Future<void> refresh() async {
    await _fetchAndUpdate();
  }

  // Método interno para obtener datos del servidor
  Future<void> _fetchAndUpdate() async {
    final cached = _localStorage.getLocalRates();

    // Si no hay caché, mostrar loading
    if (cached == null) {
      emit(RatesLoading());
    }

    try {
      // Obtener datos del servidor
      final data = await _apiService.fetchRates();

      // Guardar en caché
      await _localStorage.saveRates(data);

      // Mostrar datos nuevos
      emit(RatesLoaded(data, fromCache: false));

    } catch (e) {
      // Si hay error y tenemos caché, mostrarlo
      if (cached != null) {
        emit(RatesLoaded(cached, fromCache: true));
      } else {
        emit(RatesError('Error de conexión', cachedData: null));
      }
    }
  }

  // Cargar solo caché (para modo offline)
  void loadFromCache() {
    final cached = _localStorage.getLocalRates();
    if (cached != null) {
      emit(RatesLoaded(cached, fromCache: true));
    } else {
      emit(RatesError('Sin datos en caché', cachedData: null));
    }
  }
}