import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/history_cubit.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';

class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  String _currency = 'USD';
  int _days = 30;
  int? _selectedIndex;

  static const _currencies = ['USD', 'EUR', 'MLC'];
  static const _ranges = [7, 30, 90];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _selectedIndex = null;
    final end = DateTime.now();
    final start = end.subtract(Duration(days: _days));
    final apiCurrency = _currency == 'EUR' ? 'ECU' : _currency;
    context.read<HistoryCubit>().loadHistory(
          moneda: apiCurrency,
          desde: start,
          hasta: end,
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<HistoryCubit, HistoryState>(
      builder: (context, state) {
        return RefreshIndicator(
          onRefresh: () async => _load(),
          color: theme.colorScheme.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Gráfica', style: theme.textTheme.displaySmall),
                const SizedBox(height: 8),
                Text(
                  'Consulta la variación histórica de una moneda.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                _buildControls(context),
                const SizedBox(height: 20),
                if (state is HistoryLoading)
                  const Center(child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ))
                else if (state is HistoryError)
                  _buildError(context, state.message)
                else if (state is HistoryLoaded)
                  _buildContent(context, state)
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildControls(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _currency,
                decoration: const InputDecoration(labelText: 'Moneda'),
                items: _currencies
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _currency = value);
                  _load();
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                value: _days,
                decoration: const InputDecoration(labelText: 'Rango'),
                items: _ranges
                    .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text('$d días'),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _days = value);
                  _load();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Actualizar gráfico'),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, String message) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, HistoryLoaded state) {
    final theme = Theme.of(context);
    final points = state.points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (state.variation != null) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Variación de ${state.variation!.moneda}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Inicio: ${state.variation!.valorInicial.toStringAsFixed(2)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Final: ${state.variation!.valorFinal.toStringAsFixed(2)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Absoluta: ${state.variation!.variacionAbsoluta.toStringAsFixed(2)}',
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Porcentual: ${state.variation!.variacionPorcentual.toStringAsFixed(2)}%',
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (points.length < 2)
          _buildEmptyChart(context)
        else
          _buildChart(context, points),
      ],
    );
  }

  Widget _buildEmptyChart(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 200,
      child: Card(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.hourglass_empty_rounded, size: 48, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(height: 12),
                Text(
                  'El servidor está recolectando datos históricos...',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  'Vuelve a consultar en unos minutos.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChart(BuildContext context, List<HistoricalPoint> points) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 260,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth;
              const padding = 12.0;

              return GestureDetector(
                onTapDown: (details) {
                  final localX = details.localPosition.dx;
                  final fraction = (localX - padding) / (chartWidth - padding * 2);
                  final index = (fraction * (points.length - 1))
                      .round()
                      .clamp(0, points.length - 1);
                  setState(() => _selectedIndex = index);
                },
                child: Stack(
                  children: [
                    CustomPaint(
                      painter: _LineChartPainter(
                        points: points,
                        selectedIndex: _selectedIndex,
                      ),
                      child: const SizedBox.expand(),
                    ),
                    if (_selectedIndex != null &&
                        _selectedIndex! < points.length)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: _buildTooltip(theme, points[_selectedIndex!]),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildTooltip(ThemeData theme, HistoricalPoint point) {
    final dateStr =
        '${point.fecha.year}-${point.fecha.month.toString().padLeft(2, '0')}-${point.fecha.day.toString().padLeft(2, '0')}';
    final timeStr =
        '${point.fecha.hour.toString().padLeft(2, '0')}:${point.fecha.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '${point.valor.toStringAsFixed(2)} CUP — $dateStr $timeStr',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<HistoricalPoint> points;
  final int? selectedIndex;

  _LineChartPainter({required this.points, this.selectedIndex});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const padding = 12.0;

    final values = points.map((p) => p.valor).toList();
    final minValue = values.reduce((a, b) => a < b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final range = (maxValue - minValue).abs() < 0.0001 ? 1.0 : maxValue - minValue;

    Offset mapPoint(int index, double value) {
      final x = padding + (size.width - padding * 2) * (index / (points.length - 1));
      final y = padding + (size.height - padding * 2) * (1 - ((value - minValue) / range));
      return Offset(x, y);
    }

    // ─── Line ──────────────────────────────────────────────
    final linePaint = Paint()
      ..color = Colors.blueAccent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(mapPoint(0, points.first.valor).dx, mapPoint(0, points.first.valor).dy);
    for (var i = 1; i < points.length; i++) {
      final p = mapPoint(i, points[i].valor);
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, linePaint);

    // ─── Selected point indicator ──────────────────────────
    if (selectedIndex != null && selectedIndex! >= 0 && selectedIndex! < points.length) {
      final pt = mapPoint(selectedIndex!, points[selectedIndex!].valor);

      final indicatorPaint = Paint()
        ..color = Colors.blueAccent.withValues(alpha: 0.25)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(pt.dx, padding),
        Offset(pt.dx, size.height - padding),
        indicatorPaint,
      );

      canvas.drawCircle(pt, 6, Paint()..color = Colors.blueAccent);
      canvas.drawCircle(pt, 3, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.selectedIndex != selectedIndex;
  }
}
