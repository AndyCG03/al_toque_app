import 'package:flutter/material.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';

/// Botones para añadir los widgets, o las instrucciones si el lanzador no
/// permite hacerlo desde la app.
class BotonesWidget extends StatefulWidget {
  const BotonesWidget({super.key});

  @override
  State<BotonesWidget> createState() => _BotonesWidgetState();
}

class _BotonesWidgetState extends State<BotonesWidget> {
  late final Future<bool> _puede = WidgetService.puedeFijar();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _puede,
      builder: (context, snapshot) {
        if (snapshot.data != true) {
          return Text(
            'Mantén pulsado un espacio libre de tu pantalla de inicio, entra en '
            'Widgets y busca alTOQUE.',
            textAlign: TextAlign.center,
            style: context.textos.bodySmall,
          );
        }
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => WidgetService.fijar(compacto: false),
                icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
                label: const Text('Lista'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => WidgetService.fijar(compacto: true),
                icon: const Icon(Icons.view_week_outlined, size: 18),
                label: const Text('Compacto'),
              ),
            ),
          ],
        );
      },
    );
  }
}
