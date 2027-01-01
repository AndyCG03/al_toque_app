import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';

/// Gráfica histórica de una moneda con selector de rango y resumen.
class PanelHistorico extends StatefulWidget {
  final Historico? historico;
  final String codigo;

  const PanelHistorico({
    super.key,
    required this.historico,
    required this.codigo,
  });

  @override
  State<PanelHistorico> createState() => _PanelHistoricoState();
}

class _PanelHistoricoState extends State<PanelHistorico> {
  int _dias = 30;
  int? _indice;

  @override
  void didUpdateWidget(PanelHistorico old) {
    super.didUpdateWidget(old);
    if (old.codigo != widget.codigo) _indice = null;
  }

  @override
  Widget build(BuildContext context) {
    final puntos =
        widget.historico?.serie(widget.codigo, dias: _dias) ?? const <Punto>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 7, label: Text('7 días')),
            ButtonSegment(value: 30, label: Text('30 días')),
            ButtonSegment(value: 90, label: Text('90 días')),
          ],
          selected: {_dias},
          onSelectionChanged: (s) => setState(() {
            _dias = s.first;
            _indice = null;
          }),
        ),
        const SizedBox(height: 12),
        if (puntos.length < 2)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                widget.historico == null
                    ? 'El histórico aparecerá cuando haya conexión.'
                    : 'Todavía no hay suficientes días guardados de esta moneda.',
                textAlign: TextAlign.center,
                style: context.textos.bodySmall,
              ),
            ),
          )
        else ...[
          _grafica(context, puntos),
          const SizedBox(height: 10),
          _resumen(context, puntos),
        ],
      ],
    );
  }

  Widget _grafica(BuildContext context, List<Punto> puntos) {
    final i = (_indice ?? puntos.length - 1).clamp(0, puntos.length - 1);
    final punto = puntos[i];

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${fmtValor(punto.valor)} CUP',
              style:
                  context.textos.titleLarge!.copyWith(fontFeatures: kCifras),
            ),
            Text(fmtDiaAnio(punto.fecha), style: context.textos.labelMedium),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                void tocar(double x) => setState(() {
                      _indice = (x / box.maxWidth * (puntos.length - 1))
                          .round()
                          .clamp(0, puntos.length - 1);
                    });
                return Semantics(
                  label: 'Gráfica de los últimos $_dias días',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) => tocar(d.localPosition.dx),
                    onHorizontalDragUpdate: (d) => tocar(d.localPosition.dx),
                    child: CustomPaint(
                      size: Size(box.maxWidth, 170),
                      painter: _LineaPainter(
                        puntos: puntos,
                        seleccionado: i,
                        linea: context.colores.primary,
                        rejilla: context.colores.outlineVariant,
                        fondo: context.colores.surface,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(fmtDia(puntos.first.fecha),
                    style: context.textos.labelSmall),
                Expanded(
                  child: Text(
                    'Desliza para ver cada día',
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.labelSmall,
                  ),
                ),
                Text(fmtDia(puntos.last.fecha),
                    style: context.textos.labelSmall),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _resumen(BuildContext context, List<Punto> puntos) {
    final valores = puntos.map((p) => p.valor);
    final min = valores.reduce((a, b) => a < b ? a : b);
    final max = valores.reduce((a, b) => a > b ? a : b);
    final cambio = puntos.last.valor - puntos.first.valor;
    final pct = puntos.first.valor == 0 ? 0 : cambio / puntos.first.valor * 100;

    Widget dato(String titulo, String valor, [Color? color]) => Expanded(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Column(
                children: [
                  Text(titulo, style: context.textos.labelSmall),
                  const SizedBox(height: 2),
                  FittedBox(
                    child: Text(
                      valor,
                      style: context.textos.titleSmall!
                          .copyWith(color: color, fontFeatures: kCifras),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

    return Row(
      children: [
        dato('Mínimo', fmtValor(min)),
        const SizedBox(width: 8),
        dato('Máximo', fmtValor(max)),
        const SizedBox(width: 8),
        dato(
          'En $_dias días',
          '${fmtVariacion(double.parse(cambio.toStringAsFixed(2)))} '
              '(${cambio > 0 ? '+' : cambio < 0 ? '-' : ''}'
              '${pct.abs().toStringAsFixed(1)}%)',
          cambio == 0
              ? null
              : cambio > 0
                  ? context.tonos.sube
                  : context.tonos.baja,
        ),
      ],
    );
  }
}

class _LineaPainter extends CustomPainter {
  final List<Punto> puntos;
  final int seleccionado;
  final Color linea;
  final Color rejilla;
  final Color fondo;

  const _LineaPainter({
    required this.puntos,
    required this.seleccionado,
    required this.linea,
    required this.rejilla,
    required this.fondo,
  });

  @override
  void paint(Canvas canvas, Size size) {
    var min = puntos.first.valor;
    var max = min;
    for (final p in puntos) {
      if (p.valor < min) min = p.valor;
      if (p.valor > max) max = p.valor;
    }
    final rango = max - min;

    for (var i = 0; i < 3; i++) {
      final y = 8 + (size.height - 16) * i / 2;
      canvas.drawLine(
          Offset(0, y), Offset(size.width, y), Paint()..color = rejilla);
    }

    Offset en(int i) => Offset(
          size.width * i / (puntos.length - 1),
          rango == 0
              ? size.height / 2
              : 8 + (size.height - 16) * (1 - (puntos[i].valor - min) / rango),
        );

    final trazo = Path()..moveTo(en(0).dx, en(0).dy);
    for (var i = 1; i < puntos.length; i++) {
      trazo.lineTo(en(i).dx, en(i).dy);
    }

    final area = Path.from(trazo)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [linea.withValues(alpha: 0.22), linea.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      trazo,
      Paint()
        ..color = linea
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final p = en(seleccionado);
    canvas.drawLine(Offset(p.dx, 0), Offset(p.dx, size.height),
        Paint()..color = linea.withValues(alpha: 0.35));
    canvas.drawCircle(p, 7, Paint()..color = fondo);
    canvas.drawCircle(p, 5, Paint()..color = Marca.mango);
  }

  @override
  bool shouldRepaint(_LineaPainter old) =>
      old.puntos != puntos ||
      old.seleccionado != seleccionado ||
      old.linea != linea;
}
