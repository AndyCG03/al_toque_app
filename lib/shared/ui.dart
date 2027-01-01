import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';

/// Bandera o sigla de una moneda.
class MonedaBadge extends StatelessWidget {
  final String codigo;
  final double size;

  const MonedaBadge(this.codigo, {super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final moneda = monedaDe(codigo);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.colores.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Text(
        moneda.icono,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * (moneda.icono.length > 2 ? 0.28 : 0.46),
          fontWeight: FontWeight.w800,
          color: context.colores.onPrimaryContainer,
          height: 1.15,
        ),
      ),
    );
  }
}

/// Diferencia frente al día anterior: flecha, signo y color.
class Variacion extends StatelessWidget {
  final Tasa tasa;
  final bool detallada;

  /// Colores fijos para usar sobre fondo añil.
  final bool sobreAnil;

  const Variacion(
    this.tasa, {
    super.key,
    this.detallada = false,
    this.sobreAnil = false,
  });

  @override
  Widget build(BuildContext context) {
    final v = tasa.variacion;
    if (v == null) return const SizedBox.shrink();

    final color = v == 0
        ? (sobreAnil ? Colors.white70 : context.colores.onSurfaceVariant)
        : v > 0
            ? (sobreAnil ? Tonos.oscuro.sube : context.tonos.sube)
            : (sobreAnil ? const Color(0xFFFFA8A2) : context.tonos.baja);

    final pct = tasa.variacionPorcentual;
    final texto = v == 0
        ? (detallada ? 'Sin cambio desde ayer' : '=')
        : [
            '${v > 0 ? '▲' : '▼'} ${fmtVariacion(v)}',
            if (detallada && pct != null) '(${pct.abs().toStringAsFixed(2)}%)',
            if (detallada) 'desde ayer',
          ].join(' ');

    return Text(
      texto,
      maxLines: 1,
      semanticsLabel: v == 0
          ? 'sin cambio'
          : '${v > 0 ? 'subió' : 'bajó'} ${fmtValor(v.abs())}',
      style: context.textos.labelSmall!
          .copyWith(color: color, fontFeatures: kCifras),
    );
  }
}

/// Línea de tendencia sin ejes.
class Sparkline extends StatelessWidget {
  final List<Punto> puntos;
  final Color color;
  final double width;
  final double height;

  const Sparkline(
    this.puntos, {
    super.key,
    required this.color,
    this.width = 56,
    this.height = 26,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: puntos.length < 2
            ? null
            : CustomPaint(painter: _SparkPainter(puntos, color)),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<Punto> puntos;
  final Color color;

  const _SparkPainter(this.puntos, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    var min = puntos.first.valor;
    var max = min;
    for (final p in puntos) {
      if (p.valor < min) min = p.valor;
      if (p.valor > max) max = p.valor;
    }
    final rango = max - min;

    final path = Path();
    for (var i = 0; i < puntos.length; i++) {
      final x = size.width * i / (puntos.length - 1);
      final y = rango == 0
          ? size.height / 2
          : 2 + (size.height - 4) * (1 - (puntos[i].valor - min) / rango);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.puntos != puntos || old.color != color;
}

class TituloSeccion extends StatelessWidget {
  final String texto;

  const TituloSeccion(this.texto, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
        child: Semantics(
          header: true,
          child: Text(
            texto.toUpperCase(),
            style: context.textos.labelSmall!.copyWith(letterSpacing: 1.1),
          ),
        ),
      );
}

/// Atribución exigida por los términos de elTOQUE.
class NotaFuente extends StatelessWidget {
  final String texto;

  const NotaFuente({
    super.key,
    this.texto =
        'Fuente: elTOQUE. Valores de referencia del mercado informal, no son '
            'tasas oficiales.',
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: context.textos.bodySmall,
        ),
      );
}

class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback? onReintentar;

  const EstadoVacio({
    super.key,
    required this.icono,
    required this.titulo,
    required this.detalle,
    this.onReintentar,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: context.colores.onSurfaceVariant),
            const SizedBox(height: 14),
            Text(titulo,
                textAlign: TextAlign.center, style: context.textos.titleMedium),
            const SizedBox(height: 6),
            Text(detalle,
                textAlign: TextAlign.center, style: context.textos.bodySmall),
            if (onReintentar != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onReintentar,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      );
}
