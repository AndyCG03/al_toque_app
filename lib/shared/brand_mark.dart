import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';

/// El símbolo de alTOQUE: dos flechas de ida y vuelta alrededor del toque.
/// Geometría de `assets/brand/logo_mark.svg` (lienzo de 108 × 108).
class BrandMark extends StatelessWidget {
  final double size;

  /// Con fondo añil redondeado, como el icono de la app.
  final bool insignia;

  /// Color del arco de ida cuando no hay insignia.
  final Color? ida;

  const BrandMark({
    super.key,
    this.size = 40,
    this.insignia = false,
    this.ida,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(
        insignia: insignia,
        ida: insignia
            ? Colors.white
            : ida ??
                (Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Marca.anil),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final bool insignia;
  final Color ida;

  const _MarkPainter({required this.insignia, required this.ida});

  @override
  void paint(Canvas canvas, Size size) {
    if (insignia) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Offset.zero & size, Radius.circular(size.width * 0.28)),
        Paint()..color = Marca.anil,
      );
    }

    // Recorte del lienzo original: más aire con insignia, ceñido sin ella.
    final ventana = insignia ? 82.0 : 62.0;
    canvas.scale(size.width / ventana);
    canvas.translate(ventana / 2 - 54, ventana / 2 - 54);

    const r = Radius.circular(28);
    const ri = Radius.circular(20);
    const punta = Radius.circular(4);

    final arcoIda = Path()
      ..moveTo(29.7513, 40)
      ..arcToPoint(const Offset(81.5746, 49.1379), radius: r)
      ..lineTo(84.529, 48.6169)
      ..lineTo(79.3719, 59.6805)
      ..lineTo(70.7417, 51.048)
      ..lineTo(73.6962, 50.527)
      ..arcToPoint(const Offset(36.6795, 44), radius: ri, clockwise: false)
      ..arcToPoint(const Offset(29.7513, 40), radius: punta)
      ..close();

    final arcoVuelta = Path()
      ..moveTo(78.2487, 68)
      ..arcToPoint(const Offset(26.4254, 58.8621), radius: r)
      ..lineTo(23.471, 59.3831)
      ..lineTo(28.6281, 48.3195)
      ..lineTo(37.2583, 56.952)
      ..lineTo(34.3038, 57.473)
      ..arcToPoint(const Offset(71.3205, 64), radius: ri, clockwise: false)
      ..arcToPoint(const Offset(78.2487, 68), radius: punta)
      ..close();

    final mango = Paint()..color = Marca.mango;
    canvas.drawPath(arcoIda, Paint()..color = ida);
    canvas.drawPath(arcoVuelta, mango);
    canvas.drawCircle(const Offset(54, 54), 6.5, mango);
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.insignia != insignia || old.ida != ida;
}

/// "al" + "TOQUE" como logotipo.
class Logotipo extends StatelessWidget {
  final double size;
  final Color? color;

  const Logotipo({super.key, this.size = 22, this.color});

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      letterSpacing: -size * 0.03,
      color: color ?? context.colores.onSurface,
    );
    return Text.rich(
      TextSpan(children: [
        TextSpan(
            text: 'al', style: base.copyWith(fontWeight: FontWeight.w500)),
        TextSpan(
            text: 'TOQUE', style: base.copyWith(fontWeight: FontWeight.w800)),
      ]),
      maxLines: 1,
    );
  }
}
