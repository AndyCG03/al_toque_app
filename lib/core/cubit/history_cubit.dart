import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';

abstract class HistoryState {}

class HistoryInitial extends HistoryState {}

class HistoryLoading extends HistoryState {}

class HistoryLoaded extends HistoryState {
  final String moneda;
  final List<HistoricalPoint> points;
  final VariacionResponse? variation;

  HistoryLoaded({
    required this.moneda,
    required this.points,
    this.variation,
  });
}

class HistoryError extends HistoryState {
  final String message;

  HistoryError(this.message);
}

class HistoryCubit extends Cubit<HistoryState> {
  final ApiService _apiService;

  HistoryCubit({required ApiService apiService})
      : _apiService = apiService,
        super(HistoryInitial());

  Future<void> loadHistory({
    required String moneda,
    required DateTime desde,
    required DateTime hasta,
  }) async {
    emit(HistoryLoading());
    try {
      final points = await _apiService.fetchHistoricalRates(
        moneda: moneda,
        desde: desde,
        hasta: hasta,
      );
      final variation = await _apiService.fetchVariation(
        moneda: moneda,
        desde: desde,
        hasta: hasta,
      );
      emit(HistoryLoaded(moneda: moneda, points: points, variation: variation));
    } on ApiException catch (e) {
      emit(HistoryError(e.message));
    } catch (e) {
      emit(HistoryError('No se pudo obtener la información, revise su conexión.'));
    }
  }
}
