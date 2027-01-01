import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/models/market.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/shared/brand_mark.dart';

/// Las tasas que se pueden citar como "1 moneda = X CUP".
List<Tasa> _compartibles(Mercado mercado) => [
      for (final t in mercado.tasas)
        if (monedaDe(t.codigo).enCalculadora) t,
    ]..sort((a, b) => ordenDe(a.codigo).compareTo(ordenDe(b.codigo)));

String _fecha(Mercado m) =>
    '${fmtDia(m.actualizado.toLocal())}, ${fmtHora(m.actualizado)}';

String textoParaCompartir(Mercado mercado) {
  final lineas = [
    'Tasas en Cuba · ${_fecha(mercado)}',
    '',
    for (final t in _compartibles(mercado))
      '1 ${monedaDe(t.codigo).corto} = ${fmtValor(t.valor)} CUP'
          '${(t.variacion ?? 0) == 0 ? '' : ' (${t.variacion! > 0 ? '▲' : '▼'} ${fmtValor(t.variacion!.abs())})'}',
    '',
    'Mercado informal. Fuente: elTOQUE · vía alTOQUE',
  ];
  return lineas.join('\n');
}

Future<void> mostrarCompartir(BuildContext context, Mercado mercado) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _HojaCompartir(mercado: mercado),
  );
}

class _HojaCompartir extends StatefulWidget {
  final Mercado mercado;

  const _HojaCompartir({required this.mercado});

  @override
  State<_HojaCompartir> createState() => _HojaCompartirState();
}

class _HojaCompartirState extends State<_HojaCompartir> {
  final _captura = GlobalKey();
  bool _ocupado = false;

  Future<void> _compartirImagen() async {
    setState(() => _ocupado = true);
    try {
      final limite = _captura.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (limite == null) return;
      final imagen = await limite.toImage(pixelRatio: 3);
      final bytes = await imagen.toByteData(format: ui.ImageByteFormat.png);
      imagen.dispose();
      if (bytes == null) return;

      final archivo = File('${Directory.systemTemp.path}/altoque_tasas.png');
      await archivo.writeAsBytes(bytes.buffer.asUint8List());
      await Share.shareXFiles(
        [XFile(archivo.path, mimeType: 'image/png')],
        subject: 'Tasas en Cuba · alTOQUE',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir la imagen.')),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final texto = textoParaCompartir(widget.mercado);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: _captura,
            child: _Tarjeta(mercado: widget.mercado),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _ocupado ? null : _compartirImagen,
            icon: const Icon(Icons.image_outlined),
            label: Text(_ocupado ? 'Preparando…' : 'Compartir imagen'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Share.share(texto),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Como texto'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: texto));
                    if (context.mounted) Navigator.pop(context);
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copiar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// La imagen que se comparte: siempre igual, sin importar el tema.
class _Tarjeta extends StatelessWidget {
  final Mercado mercado;

  const _Tarjeta({required this.mercado});

  @override
  Widget build(BuildContext context) {
    TextStyle estilo(double size, FontWeight peso, [Color c = Colors.white]) =>
        TextStyle(
          fontFamily: 'Manrope',
          fontSize: size,
          fontWeight: peso,
          color: c,
          fontFeatures: kCifras,
        );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Marca.anil, Marca.anilOscuro],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const BrandMark(size: 30, ida: Colors.white),
              const SizedBox(width: 8),
              const Logotipo(size: 20, color: Colors.white),
              const Spacer(),
              Text(_fecha(mercado),
                  style: estilo(12, FontWeight.w600, Colors.white70)),
            ],
          ),
          const SizedBox(height: 14),
          for (final t in _compartibles(mercado))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text('1 ${monedaDe(t.codigo).corto}',
                      style: estilo(15, FontWeight.w600, Colors.white70)),
                  const Spacer(),
                  Text('${fmtValor(t.valor)} CUP',
                      style: estilo(17, FontWeight.w800)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text('Mercado informal · Fuente: elTOQUE',
              textAlign: TextAlign.center,
              style: estilo(11.5, FontWeight.w600, Marca.mango)),
        ],
      ),
    );
  }
}
