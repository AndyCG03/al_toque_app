import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/shared/ui.dart';

const _montosRapidos = [1, 10, 50, 100, 500, 1000];

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final LocalStorageService _storage = context.read<LocalStorageService>();
  late final TextEditingController _monto;
  late String _de;
  late String _a;
  late bool _oficial;

  @override
  void initState() {
    super.initState();
    _monto = TextEditingController(
        text: _storage.leer<String>('calc_monto') ?? '100');
    _de = _storage.leer<String>('calc_de') ?? 'USD';
    _a = _storage.leer<String>('calc_a') ?? 'CUP';
    _oficial = _storage.leer<bool>('calc_oficial') ?? false;
  }

  @override
  void dispose() {
    _monto.dispose();
    super.dispose();
  }

  void _cambiar(VoidCallback cambio) {
    setState(cambio);
    _storage.guardar('calc_monto', _monto.text);
    _storage.guardar('calc_de', _de);
    _storage.guardar('calc_a', _a);
    _storage.guardar('calc_oficial', _oficial);
  }

  /// CUP por unidad de cada moneda según la base elegida.
  Map<String, double> _tasas(MarketState state) {
    final mapa = <String, double>{'CUP': 1};
    if (_oficial) {
      mapa.addAll(state.formales?.bcc ?? const {});
    } else {
      for (final t in state.mercado?.tasas ?? const []) {
        if (monedaDe(t.codigo).enCalculadora) mapa[t.codigo] = t.valor;
      }
    }
    return mapa;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final favoritas = context.watch<PrefsCubit>().state.favoritas;
    final tasas = _tasas(state);

    if (tasas.length < 2) {
      return ListView(
        children: [
          EstadoVacio(
            icono: Icons.calculate_outlined,
            titulo: 'La calculadora necesita las tasas',
            detalle: state.error ?? 'Aparecerán en cuanto haya conexión.',
            onReintentar: () =>
                context.read<MarketCubit>().actualizar(forzar: true),
          ),
        ],
      );
    }

    // Primero las del usuario, luego el resto.
    final codigos = tasas.keys.toList()
      ..sort((a, b) {
        int peso(String c) {
          if (c == 'CUP') return -1;
          final i = favoritas.indexOf(c);
          return i >= 0 ? i : 100 + ordenDe(c);
        }

        return peso(a).compareTo(peso(b));
      });

    final de = tasas.containsKey(_de) ? _de : codigos[1];
    final a = tasas.containsKey(_a) ? _a : 'CUP';
    final monto = double.tryParse(_monto.text.replaceAll(',', '.')) ?? 0;
    double convertir(String destino) => monto * tasas[de]! / tasas[destino]!;
    final resultado = convertir(a);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: false, label: Text('Informal')),
            ButtonSegment(value: true, label: Text('Oficial BCC')),
          ],
          selected: {_oficial},
          onSelectionChanged: (s) => _cambiar(() => _oficial = s.first),
        ),
        const SizedBox(height: 14),
        _lado(
          etiqueta: 'Tienes',
          codigo: de,
          codigos: codigos,
          onElegir: (c) => _cambiar(() {
            if (c == a) _a = de;
            _de = c;
          }),
          child: TextField(
            controller: _monto,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d*')),
              LengthLimitingTextInputFormatter(12),
            ],
            textAlign: TextAlign.right,
            style: context.textos.displayMedium!
                .copyWith(fontFeatures: kCifras),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: '0',
              isCollapsed: true,
            ),
            onChanged: (_) => _cambiar(() {}),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: IconButton.filled(
              tooltip: 'Invertir',
              style: IconButton.styleFrom(
                backgroundColor: Marca.mango,
                foregroundColor: Marca.tinta,
              ),
              onPressed: () => _cambiar(() {
                _de = a;
                _a = de;
              }),
              icon: const Icon(Icons.swap_vert_rounded),
            ),
          ),
        ),
        _lado(
          etiqueta: 'Recibes',
          codigo: a,
          codigos: codigos,
          onElegir: (c) => _cambiar(() {
            if (c == de) _de = a;
            _a = c;
          }),
          child: InkWell(
            onTap: () => _copiar(resultado),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      fmtMonto(resultado),
                      style: context.textos.displayMedium!.copyWith(
                        color: context.colores.primary,
                        fontFeatures: kCifras,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.copy_rounded,
                    size: 18, color: context.colores.onSurfaceVariant),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          '1 ${monedaDe(de).corto} = '
          '${fmtMonto(tasas[de]! / tasas[a]!)} ${monedaDe(a).corto}',
          textAlign: TextAlign.center,
          style: context.textos.labelMedium,
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final n in _montosRapidos)
              ActionChip(
                label: Text('$n'),
                onPressed: () => _cambiar(() => _monto.text = '$n'),
              ),
          ],
        ),
        TituloSeccion(
          '${fmtMonto(monto)} ${monedaDe(de).corto} en otras monedas',
        ),
        Card(
          child: Column(
            children: [
              for (final c in codigos.where((c) => c != de))
                ListTile(
                  leading: MonedaBadge(c, size: 36),
                  title: Text(monedaDe(c).corto,
                      style: context.textos.titleSmall),
                  trailing: Text(
                    fmtMonto(convertir(c)),
                    style: context.textos.titleMedium!
                        .copyWith(fontFeatures: kCifras),
                  ),
                  selected: c == a,
                  onTap: () => _cambiar(() => _a = c),
                ),
            ],
          ),
        ),
        NotaFuente(
          texto: _oficial
              ? 'Tasa oficial del BCC, vía elTOQUE.'
              : 'Mercado informal según elTOQUE. Valores de referencia.',
        ),
      ],
    );
  }

  Future<void> _copiar(double valor) async {
    await Clipboard.setData(ClipboardData(text: fmtMonto(valor)));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Resultado copiado')));
  }

  Widget _lado({
    required String etiqueta,
    required String codigo,
    required List<String> codigos,
    required ValueChanged<String> onElegir,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(etiqueta, style: context.textos.labelSmall),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _elegir(codigos, codigo, onElegir),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        MonedaBadge(codigo, size: 38),
                        const SizedBox(width: 8),
                        Text(monedaDe(codigo).corto,
                            style: context.textos.titleMedium),
                        const Icon(Icons.expand_more_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: child),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _elegir(
    List<String> codigos,
    String actual,
    ValueChanged<String> onElegir,
  ) async {
    FocusScope.of(context).unfocus();
    final elegido = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          for (final c in codigos)
            ListTile(
              leading: MonedaBadge(c, size: 36),
              title: Text(monedaDe(c).corto, style: context.textos.titleSmall),
              subtitle: Text(monedaDe(c).nombre),
              trailing: c == actual ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, c),
            ),
        ],
      ),
    );
    if (elegido != null) onElegir(elegido);
  }
}
