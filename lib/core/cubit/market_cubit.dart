import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';

class MarketState {
  final Mercado? mercado;
  final Historico? historico;
  final Formales? formales;
  final bool actualizando;

  /// Último error de actualización; los datos en pantalla siguen siendo válidos.
  final String? error;

  const MarketState({
    this.mercado,
    this.historico,
    this.formales,
    this.actualizando = false,
    this.error,
  });

  MarketState copyWith({
    Mercado? mercado,
    Historico? historico,
    Formales? formales,
    bool? actualizando,
    String? Function()? error,
  }) =>
      MarketState(
        mercado: mercado ?? this.mercado,
        historico: historico ?? this.historico,
        formales: formales ?? this.formales,
        actualizando: actualizando ?? this.actualizando,
        error: error == null ? this.error : error(),
      );
}

class MarketCubit extends Cubit<MarketState> {
  static const _claves = [
    'tasas', 'tasas_at', 'historico', 'historico_at', 'formales', 'formales_at',
  ];
  static const _vigenciaDiaria = Duration(hours: 1);
  static const _vigenciaAlVolver = Duration(minutes: 5);

  final ApiService _api;
  final LocalStorageService _storage;

  MarketCubit({required ApiService api, required LocalStorageService storage})
      : _api = api,
        _storage = storage,
        super(const MarketState());

  /// JSON de las tasas actuales, para los widgets.
  String? get snapshot => _storage.leer<String>('tasas');

  int? get snapshotAt => _storage.leer<int>('tasas_at');

  /// Muestra la caché al instante y actualiza en segundo plano.
  Future<void> cargar() async {
    emit(state.copyWith(
      mercado: _deCache('tasas', Mercado.parse),
      historico: _deCache('historico', Historico.parse),
      formales: _deCache('formales', Formales.parse),
    ));
    await _importarWidget();
    await actualizar();
  }

  Future<void> actualizar({bool forzar = false}) async {
    if (state.actualizando) return;
    emit(state.copyWith(actualizando: true, error: () => null));

    String? error;
    await Future.wait([
      _traer('tasas', _api.tasas, Mercado.parse,
              (m) => emit(state.copyWith(mercado: m)))
          .then((e) => error ??= e),
      if (forzar || _vencido('historico', _vigenciaDiaria))
        _traer('historico', _api.historico, Historico.parse,
                (h) => emit(state.copyWith(historico: h)))
            .then((e) => error ??= e),
      if (forzar || _vencido('formales', _vigenciaDiaria))
        _traer('formales', _api.formales, Formales.parse,
                (f) => emit(state.copyWith(formales: f)))
            .then((e) => error ??= e),
    ]);

    if (!isClosed) {
      emit(state.copyWith(actualizando: false, error: () => error));
    }
  }

  /// Al volver a la app: recoge lo que bajó el widget y refresca si hace falta.
  Future<void> alVolver() async {
    await _importarWidget();
    if (_vencido('tasas', _vigenciaAlVolver)) await actualizar();
  }

  Future<void> borrarCache() async {
    await _storage.borrar(_claves);
    emit(const MarketState());
    await actualizar(forzar: true);
  }

  Future<String?> _traer<T>(
    String clave,
    Future<String> Function() pedir,
    T Function(String) leer,
    void Function(T) aplicar,
  ) async {
    try {
      final body = await pedir();
      final datos = leer(body);
      await _storage.guardar(clave, body);
      await _storage.guardar(
          '${clave}_at', DateTime.now().millisecondsSinceEpoch);
      if (!isClosed) aplicar(datos);
      return null;
    } on ApiException catch (e) {
      return e.mensaje;
    } catch (_) {
      return 'Llegó una respuesta que la app no entiende.';
    }
  }

  Future<void> _importarWidget() async {
    final widget = await WidgetService.snapshot();
    if (widget == null || widget.at <= (snapshotAt ?? 0)) return;
    try {
      final mercado = Mercado.parse(widget.json);
      await _storage.guardar('tasas', widget.json);
      await _storage.guardar('tasas_at', widget.at);
      emit(state.copyWith(mercado: mercado));
    } catch (_) {}
  }

  bool _vencido(String clave, Duration vigencia) {
    final at = _storage.leer<int>('${clave}_at');
    if (at == null) return true;
    return DateTime.now().millisecondsSinceEpoch - at > vigencia.inMilliseconds;
  }

  T? _deCache<T>(String clave, T Function(String) leer) {
    final body = _storage.leer<String>(clave);
    if (body == null) return null;
    try {
      return leer(body);
    } catch (_) {
      return null;
    }
  }
}
