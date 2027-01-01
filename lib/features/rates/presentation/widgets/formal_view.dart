import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/shared/ui.dart';

const _bcc = 'bcc';

/// Tasa oficial del BCC y compra/venta de bancos y CADECA.
class VistaFormal extends StatefulWidget {
  final Formales formales;
  final Mercado? mercado;

  const VistaFormal({super.key, required this.formales, this.mercado});

  @override
  State<VistaFormal> createState() => _VistaFormalState();
}

class _VistaFormalState extends State<VistaFormal> {
  String _elegida = _bcc;

  @override
  Widget build(BuildContext context) {
    final formales = widget.formales;
    Institucion? institucion;
    for (final i in formales.instituciones) {
      if (i.id == _elegida) institucion = i;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _chip(_bcc, 'BCC oficial'),
              for (final i in formales.instituciones) _chip(i.id, i.etiqueta),
            ],
          ),
        ),
        const SizedBox(height: 10),
        institucion == null ? _tablaBcc(context) : _tabla(context, institucion),
        const NotaFuente(
          texto: 'Fuente: elTOQUE, a partir de lo que publican el BCC, los '
              'bancos y CADECA. Confirma en la entidad antes de operar.',
        ),
      ],
    );
  }

  Widget _chip(String id, String texto) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(texto),
          selected: _elegida == id,
          onSelected: (_) => setState(() => _elegida = id),
        ),
      );

  Widget _tablaBcc(BuildContext context) {
    final codigos = widget.formales.bcc.keys.toList()
      ..sort((a, b) => ordenDe(a).compareTo(ordenDe(b)));
    if (codigos.isEmpty) {
      return const EstadoVacio(
        icono: Icons.account_balance_outlined,
        titulo: 'Sin tasa oficial',
        detalle: 'El BCC todavía no publica la de hoy.',
      );
    }
    final fecha = widget.formales.fechaBcc;

    return _Tabla(
      titulo: 'Banco Central de Cuba',
      subtitulo: fecha == null ? 'Tasa oficial' : 'Oficial del ${fmtDia(fecha)}',
      columnas: const ['Oficial', 'Informal'],
      filas: [
        for (final c in codigos)
          (
            c,
            fmtValor(widget.formales.bcc[c]!),
            switch (widget.mercado?.tasa(c)) {
              final t? => fmtValor(t.valor),
              null => '—',
            },
          ),
      ],
    );
  }

  Widget _tabla(BuildContext context, Institucion i) {
    final codigos = i.tasas.keys.toList()
      ..sort((a, b) => ordenDe(a).compareTo(ordenDe(b)));
    final antigua = DateTime.now().difference(i.fecha).inDays > 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (antigua)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Sin cambios publicados desde el ${fmtDia(i.fecha)}.',
              style: context.textos.labelMedium!
                  .copyWith(color: context.tonos.aviso),
            ),
          ),
        _Tabla(
          titulo: i.etiqueta,
          subtitulo: 'Publicada el ${fmtDia(i.fecha)}',
          columnas: const ['Compra', 'Venta'],
          filas: [
            for (final c in codigos)
              (c, fmtValor(i.tasas[c]!.compra), fmtValor(i.tasas[c]!.venta)),
          ],
          pie: 'Compra: CUP que te pagan por 1. Venta: CUP que pagas por 1.',
        ),
      ],
    );
  }
}

class _Tabla extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final List<String> columnas;
  final List<(String, String, String)> filas;
  final String? pie;

  const _Tabla({
    required this.titulo,
    required this.subtitulo,
    required this.columnas,
    required this.filas,
    this.pie,
  });

  @override
  Widget build(BuildContext context) {
    Widget celda(String texto, TextStyle estilo) => SizedBox(
          width: 88,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(texto, style: estilo),
          ),
        );
    final cifra = context.textos.titleSmall!.copyWith(fontFeatures: kCifras);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: context.textos.titleMedium),
            Text(subtitulo, style: context.textos.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: Text('Moneda', style: context.textos.labelSmall)),
                for (final c in columnas) celda(c, context.textos.labelSmall!),
              ],
            ),
            for (final (codigo, a, b) in filas) ...[
              const Divider(height: 14),
              Row(
                children: [
                  MonedaBadge(codigo, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(codigo, style: context.textos.titleSmall),
                  ),
                  celda(a, cifra),
                  celda(b, cifra),
                ],
              ),
            ],
            if (pie != null) ...[
              const SizedBox(height: 12),
              Text(pie!, style: context.textos.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
