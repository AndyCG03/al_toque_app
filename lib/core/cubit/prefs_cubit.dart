import 'package:bloc/bloc.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';

const List<String> kFavoritasIniciales = ['USD', 'EUR', 'ZELLE'];

class Prefs {
  /// Monedas del usuario, en su orden: encabezan la lista y los widgets.
  final List<String> favoritas;
  final bool introVista;

  const Prefs({required this.favoritas, required this.introVista});

  Prefs copyWith({List<String>? favoritas, bool? introVista}) => Prefs(
        favoritas: favoritas ?? this.favoritas,
        introVista: introVista ?? this.introVista,
      );
}

class PrefsCubit extends Cubit<Prefs> {
  final LocalStorageService _storage;

  PrefsCubit(this._storage)
      : super(Prefs(
          favoritas:
              _storage.leer<List>('favoritas')?.cast<String>().toList() ??
                  kFavoritasIniciales,
          introVista: _storage.leer<bool>('intro_vista') ?? false,
        ));

  void alternar(String codigo) {
    final lista = [...state.favoritas];
    if (!lista.remove(codigo)) lista.add(codigo);
    // Siempre queda al menos una: es la que encabeza la app.
    if (lista.isEmpty) return;
    _guardar(lista);
  }

  void mover(int desde, int hasta) {
    final lista = [...state.favoritas];
    final item = lista.removeAt(desde);
    lista.insert(hasta, item);
    _guardar(lista);
  }

  void terminarIntro() {
    _storage.guardar('intro_vista', true);
    emit(state.copyWith(introVista: true));
  }

  void _guardar(List<String> lista) {
    _storage.guardar('favoritas', lista);
    emit(state.copyWith(favoritas: lista));
  }
}
