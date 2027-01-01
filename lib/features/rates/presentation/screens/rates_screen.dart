import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/features/rates/presentation/screens/detail_screen.dart';
import 'package:tasas_eltoque/features/rates/presentation/widgets/formal_view.dart';
import 'package:tasas_eltoque/features/rates/presentation/widgets/share_sheet.dart';
import 'package:tasas_eltoque/shared/ui.dart';

class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});

  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  bool _formal = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final favoritas = context.watch<PrefsCubit>().state.favoritas;

    return RefreshIndicator(
      onRefresh: () => context.read<MarketCubit>().actualizar(forzar: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Informal')),
              ButtonSegment(value: true, label: Text('Oficial y bancos')),
            ],
            selected: {_formal},
            onSelectionChanged: (s) => setState(() => _formal = s.first),
          ),
          const SizedBox(height: 10),
          // La hora es la del mercado informal: en la vista oficial cada
          // entidad lleva su propia fecha.
          if (!_formal || state.error != null) _Estado(state: state),
          if (_formal)
            ..._vistaFormal(context, state)
          else
            ..._vistaInformal(context, state, favoritas),
        ],
      ),
    );
  }

  List<Widget> _sinDatos(BuildContext context, MarketState state) => [
        if (state.actualizando)
          const _Esqueleto()
        else
          EstadoVacio(
            icono: Icons.cloud_off_rounded,
            titulo: 'Todavía no hay tasas',
            detalle: state.error ?? 'Desliza hacia abajo para actualizar.',
            onReintentar: () =>
                context.read<MarketCubit>().actualizar(forzar: true),
          ),
      ];

  List<Widget> _vistaFormal(BuildContext context, MarketState state) {
    final formales = state.formales;
    if (formales == null) return _sinDatos(context, state);
    return [VistaFormal(formales: formales, mercado: state.mercado)];
  }

  List<Widget> _vistaInformal(
    BuildContext context,
    MarketState state,
    List<String> favoritas,
  ) {
    final mercado = state.mercado;
    if (mercado == null) return _sinDatos(context, state);

    final destacadas = [
      for (final codigo in favoritas)
        if (mercado.tasa(codigo) case final tasa?) tasa,
    ];
    final ordenadas = [...mercado.tasas]
      ..sort((a, b) => ordenDe(a.codigo).compareTo(ordenDe(b.codigo)));

    const titulos = {
      Grupo.divisa: 'Divisas',
      Grupo.pago: 'Pagos',
      Grupo.cripto: 'Cripto',
    };

    return [
      if (destacadas.isNotEmpty) _Destacadas(destacadas),
      for (final grupo in Grupo.values)
        if (ordenadas.any((t) => monedaDe(t.codigo).grupo == grupo)) ...[
          TituloSeccion(titulos[grupo]!),
          Card(
            child: Column(
              children: [
                for (final (i, tasa) in ordenadas
                    .where((t) => monedaDe(t.codigo).grupo == grupo)
                    .indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 70),
                  _Fila(
                    tasa: tasa,
                    puntos: state.historico?.serie(tasa.codigo, dias: 30) ??
                        const [],
                    favorita: favoritas.contains(tasa.codigo),
                  ),
                ],
              ],
            ),
          ),
        ],
      const SizedBox(height: 16),
      OutlinedButton.icon(
        onPressed: () => mostrarCompartir(context, mercado),
        icon: const Icon(Icons.share_rounded, size: 18),
        label: const Text('Compartir tasas'),
      ),
      const NotaFuente(),
    ];
  }
}

void _abrirDetalle(BuildContext context, String codigo) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => DetailScreen(codigo: codigo)),
  );
}

/// Cuándo se actualizó y, si algo falló, qué pasó.
class _Estado extends StatelessWidget {
  final MarketState state;

  const _Estado({required this.state});

  @override
  Widget build(BuildContext context) {
    final mercado = state.mercado;
    if (mercado == null) return const SizedBox(height: 4);

    final atrasado =
        DateTime.now().difference(mercado.actualizado).inHours >= 3;
    final color = atrasado || state.error != null
        ? context.tonos.aviso
        : context.colores.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          state.actualizando
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  state.error != null
                      ? Icons.cloud_off_rounded
                      : Icons.schedule_rounded,
                  size: 14,
                  color: color,
                ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              state.error != null
                  ? '${state.error} Datos de ${hace(mercado.actualizado)}.'
                  : 'elTOQUE actualizó ${hace(mercado.actualizado)}',
              style: context.textos.labelMedium!.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Las monedas del usuario, grandes y a primera vista.
class _Destacadas extends StatelessWidget {
  final List<Tasa> tasas;

  const _Destacadas(this.tasas);

  @override
  Widget build(BuildContext context) {
    final principal = tasas.first;
    final resto = tasas.skip(1).toList();
    const tenue = Color(0xCCFFFFFF);

    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Marca.anil, Marca.anilOscuro],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => _abrirDetalle(context, principal.codigo),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1 ${monedaDe(principal.codigo).corto} · '
                      '${monedaDe(principal.codigo).nombre}',
                      style: context.textos.labelLarge!.copyWith(color: tenue),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: fmtValor(principal.valor)),
                            TextSpan(
                              text: '  CUP',
                              style: context.textos.titleLarge!
                                  .copyWith(color: Marca.mango),
                            ),
                          ],
                        ),
                        style: context.textos.displayLarge!.copyWith(
                          color: Colors.white,
                          fontFeatures: kCifras,
                        ),
                      ),
                    ),
                    Variacion(principal, detallada: true, sobreAnil: true),
                  ],
                ),
              ),
            ),
            if (resto.isNotEmpty) ...[
              const Divider(height: 1, color: Color(0x33FFFFFF)),
              Padding(
                padding: const EdgeInsets.all(8),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final porFila = resto.length < 3 ? resto.length : 3;
                    return Wrap(
                      children: [
                        for (final t in resto)
                          SizedBox(
                            width: box.maxWidth / porFila,
                            child: _Mini(t),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  final Tasa tasa;

  const _Mini(this.tasa);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _abrirDetalle(context, tasa.codigo),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1 ${monedaDe(tasa.codigo).corto}',
              style: context.textos.labelSmall!
                  .copyWith(color: const Color(0xCCFFFFFF)),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                fmtValor(tasa.valor),
                style: context.textos.titleLarge!.copyWith(
                  color: Colors.white,
                  fontFeatures: kCifras,
                ),
              ),
            ),
            Variacion(tasa, sobreAnil: true),
          ],
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  final Tasa tasa;
  final List<Punto> puntos;
  final bool favorita;

  const _Fila({
    required this.tasa,
    required this.puntos,
    required this.favorita,
  });

  @override
  Widget build(BuildContext context) {
    final moneda = monedaDe(tasa.codigo);
    // La línea se colorea por su propia forma, no por el cambio de hoy.
    final tendencia =
        puntos.length < 2 ? 0.0 : puntos.last.valor - puntos.first.valor;

    return InkWell(
      onTap: () => _abrirDetalle(context, tasa.codigo),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            MonedaBadge(tasa.codigo),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          moneda.corto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textos.titleMedium,
                        ),
                      ),
                      if (favorita) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.star_rounded,
                            size: 14, color: Marca.mango),
                      ],
                    ],
                  ),
                  Text(
                    moneda.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Sparkline(
              puntos,
              width: 48,
              color: tendencia == 0
                  ? context.colores.primary
                  : tendencia > 0
                      ? context.tonos.sube
                      : context.tonos.baja,
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 88,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      fmtValor(tasa.valor),
                      style: context.textos.titleMedium!
                          .copyWith(fontFeatures: kCifras),
                    ),
                  ),
                  Variacion(tasa),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Marcadores mientras llega la primera respuesta.
class _Esqueleto extends StatefulWidget {
  const _Esqueleto();

  @override
  State<_Esqueleto> createState() => _EsqueletoState();
}

class _EsqueletoState extends State<_Esqueleto>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cargando tasas',
      child: FadeTransition(
        opacity: _controller,
        child: Column(
          children: [
            for (final alto in const [170.0, 66.0, 66.0, 66.0, 66.0])
              Container(
                height: alto,
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: context.colores.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
