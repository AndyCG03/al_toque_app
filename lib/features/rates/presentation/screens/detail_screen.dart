import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/shared/history_chart.dart';
import 'package:tasas_eltoque/shared/ui.dart';

/// Todo sobre una moneda: valor, tendencia, referencias y conversiones.
class DetailScreen extends StatelessWidget {
  final String codigo;

  const DetailScreen({super.key, required this.codigo});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final favorita =
        context.watch<PrefsCubit>().state.favoritas.contains(codigo);
    final moneda = monedaDe(codigo);
    final tasa = state.mercado?.tasa(codigo);

    return Scaffold(
      appBar: AppBar(
        title: Text(moneda.corto),
        actions: [
          IconButton(
            tooltip: favorita ? 'Quitar de mis monedas' : 'Seguir esta moneda',
            onPressed: () => context.read<PrefsCubit>().alternar(codigo),
            icon: Icon(
              favorita ? Icons.star_rounded : Icons.star_border_rounded,
              color: favorita ? Marca.mango : null,
            ),
          ),
          if (tasa != null && moneda.enCalculadora)
            IconButton(
              tooltip: 'Compartir',
              onPressed: () => Share.share(
                '1 ${moneda.corto} = ${fmtValor(tasa.valor)} CUP en el mercado '
                'informal de Cuba. Fuente: elTOQUE · vía alTOQUE',
              ),
              icon: const Icon(Icons.share_rounded),
            ),
        ],
      ),
      body: tasa == null
          ? const EstadoVacio(
              icono: Icons.hourglass_empty_rounded,
              titulo: 'Sin datos de esta moneda',
              detalle: 'elTOQUE no la publicó en la última actualización.',
            )
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  _cabecera(context, moneda, tasa),
                  const SizedBox(height: 16),
                  PanelHistorico(historico: state.historico, codigo: codigo),
                  ..._referencias(context, state.formales),
                  if (moneda.enCalculadora) ..._conversiones(context, tasa),
                  const NotaFuente(),
                ],
              ),
            ),
    );
  }

  Widget _cabecera(BuildContext context, Moneda moneda, Tasa tasa) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MonedaBadge(codigo),
                const SizedBox(width: 12),
                Expanded(
                  child:
                      Text(moneda.nombre, style: context.textos.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${fmtValor(tasa.valor)} CUP',
                style: context.textos.displayMedium!
                    .copyWith(fontFeatures: kCifras),
              ),
            ),
            Variacion(tasa, detallada: true),
            const SizedBox(height: 10),
            Text(
              !moneda.enCalculadora
                  ? 'Referencia de elTOQUE. No es el precio de una moneda '
                      'completa, por eso no entra en la calculadora.'
                  : tasa.calculo == 'ema'
                      ? 'Media móvil (EMA): hoy hubo pocas ofertas para sacar '
                          'la mediana.'
                      : 'Mediana de las ofertas de las últimas 24 horas.',
              style: context.textos.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _referencias(BuildContext context, Formales? formales) {
    if (formales == null) return const [];
    final filas = <(String, String)>[
      if (formales.bcc[codigo] case final oficial?)
        ('BCC oficial', '${fmtValor(oficial)} CUP'),
      for (final i in formales.instituciones)
        if (i.tasas[codigo] case final cv?)
          (i.etiqueta, '${fmtValor(cv.compra)} · ${fmtValor(cv.venta)}'),
    ];
    if (filas.isEmpty) return const [];

    return [
      const TituloSeccion('Oficial y bancos (compra · venta)'),
      Card(
        child: Column(
          children: [
            for (final (i, fila) in filas.indexed) ...[
              if (i > 0) const Divider(height: 1),
              _FilaDato(fila.$1, fila.$2),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _conversiones(BuildContext context, Tasa tasa) {
    final corto = monedaDe(codigo).corto;
    return [
      const TituloSeccion('Cambios rápidos'),
      Card(
        child: Column(
          children: [
            for (final (i, monto) in const [5, 10, 20, 50, 100].indexed) ...[
              if (i > 0) const Divider(height: 1),
              _FilaDato(
                '$monto $corto',
                '${fmtValor(monto * tasa.valor)} CUP',
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

class _FilaDato extends StatelessWidget {
  final String etiqueta;
  final String valor;

  const _FilaDato(this.etiqueta, this.valor);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Expanded(child: Text(etiqueta, style: context.textos.bodyMedium)),
            const SizedBox(width: 12),
            Text(
              valor,
              style: context.textos.titleSmall!.copyWith(fontFeatures: kCifras),
            ),
          ],
        ),
      );
}
