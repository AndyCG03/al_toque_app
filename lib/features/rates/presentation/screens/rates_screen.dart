// lib/features/rates/presentation/screens/rates_screen.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:tasas_eltoque/core/cubit/rates_cubit.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';

class RatesScreen extends StatefulWidget {
  const RatesScreen({super.key});

  @override
  State<RatesScreen> createState() => _RatesScreenState();
}

class _RatesScreenState extends State<RatesScreen> {
  final GlobalKey _captureKey = GlobalKey();
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    context.read<RatesCubit>().fetchRates();
  }

  Future<void> _shareRates() async {
    setState(() => _sharing = true);
    try {
      final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = Directory.systemTemp;
      final file = File('${dir.path}/tasas.png');
      await file.writeAsBytes(byteData.buffer.asUint8List());

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Tasas de Cambio - alTOQUE',
      );
    } catch (_) {
      // Ignorar errores de share
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RatesCubit, RatesState>(
      builder: (context, state) {
        final isRefreshing = state is RatesLoaded && state.isRefreshing;
        return RefreshIndicator(
          onRefresh: () => context.read<RatesCubit>().refresh(),
          color: Theme.of(context).colorScheme.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (isRefreshing)
                SliverToBoxAdapter(
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(context, state),
                    const SizedBox(height: 16),
                    RepaintBoundary(
                      key: _captureKey,
                      child: _buildContent(context, state),
                    ),
                    if (state is RatesLoaded || (state is RatesError && state.cachedData != null)) ...[
                      const SizedBox(height: 12),
                      _buildShareButton(context),
                    ],
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, RatesState state) {
    final theme = Theme.of(context);
    RateModel? data;
    bool fromCache = false;

    if (state is RatesLoaded) {
      data = state.data;
      fromCache = state.isFromCache;
    } else if (state is RatesError && state.cachedData != null) {
      data = state.cachedData;
      fromCache = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tasas de Cambio',
          style: theme.textTheme.displaySmall,
        ),
        if (data != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.access_time_outlined,
                size: 14,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                _formatLastUpdate(data.date, data.timeFormatted),
                style: theme.textTheme.labelMedium,
              ),
              if (fromCache) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warningColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Caché',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warningColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
        if (state is RatesLoaded && state.isUnchanged) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.positiveColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline, size: 16, color: AppColors.positiveColor),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(
                      'Los datos ya están actualizados',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppColors.positiveColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (state is RatesError) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.negativeColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              state.message,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.negativeColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildContent(BuildContext context, RatesState state) {
    if (state is RatesLoading) {
      return _buildLoadingShimmer(context);
    }

    RateModel? data;
    RateModel? previous;
    if (state is RatesLoaded) {
      data = state.data;
      previous = state.previousRates;
    } else if (state is RatesError) {
      data = state.cachedData;
    }

    if (data == null) {
      return _buildEmptyState(context);
    }

    return _buildRatesList(context, data, previousRates: previous);
  }

  final List<String> _allowedCurrencies = ['USD', 'EUR', 'MLC'];

  Widget _buildRatesList(BuildContext context, RateModel data, {RateModel? previousRates}) {
    final theme = Theme.of(context);

    final entries = data.tasas.entries
        .where((entry) => _allowedCurrencies.contains(entry.key))
        .toList();

    if (entries.isEmpty) {
      return Center(
        child: Column(
          children: [
            Icon(
              Icons.info_outline,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              'No hay tasas disponibles',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }

    entries.sort((a, b) {
      final order = ['USD', 'EUR', 'MLC'];
      final aIndex = order.indexOf(a.key);
      final bIndex = order.indexOf(b.key);
      if (aIndex == -1) return 1;
      if (bIndex == -1) return -1;
      return aIndex.compareTo(bIndex);
    });

    return Column(
      children: [
        ...entries.mapIndexed((index, entry) {
          final prevValue = previousRates?.tasas[entry.key];
          return AnimatedOpacity(
            opacity: 1.0,
            duration: Duration(milliseconds: 300 + (index * 60)),
            child: _RateCard(
              currency: entry.key,
              rate: entry.value,
              previousRate: prevValue,
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildLoadingShimmer(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: List.generate(3, (index) => _ShimmerCard(theme: theme)),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.currency_exchange_outlined,
            size: 56,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 16),
          Text(
            'No hay datos disponibles',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Conecta a internet y desliza hacia arriba para actualizar',
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _sharing ? null : _shareRates,
        icon: _sharing
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.primary),
              )
            : const Icon(Icons.share_rounded, size: 18),
        label: Text(_sharing ? 'Generando captura…' : 'Compartir captura'),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: theme.colorScheme.primary, width: 1.5),
          foregroundColor: theme.colorScheme.primary,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  String _formatLastUpdate(String date, String time) {
    try {
      final parts = date.split('-');
      if (parts.length != 3) return '$date $time';
      final d = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
        int.parse(time.split(':')[0]),
        int.parse(time.split(':')[1]),
      );
      final diff = DateTime.now().difference(d);
      if (diff.inMinutes < 1) return 'Actualizado hace unos segundos';
      if (diff.inMinutes < 60) return 'Actualizado hace ${diff.inMinutes} min';
      return 'Actualizado hace ${diff.inHours} h';
    } catch (_) {
      return '$date $time';
    }
  }
}

// ─── RATE CARD ───────────────────────────────────────────────────────────────

class _RateCard extends StatelessWidget {
  final String currency;
  final double rate;
  final double? previousRate;

  const _RateCard({
    required this.currency,
    required this.rate,
    this.previousRate,
  });

  static const Map<String, String> _currencyNames = {
    'USD': 'Dólar Estadounidense',
    'EUR': 'Euro',
    'MLC': 'Moneda Libre Convertible',
  };

  static const Map<String, String> _currencySymbols = {
    'USD': '\$',
    'EUR': '€',
    'MLC': 'MLC',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final name = _currencyNames[currency] ?? currency;
    final symbol = _currencySymbols[currency] ?? currency;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _currencyIcon(currency, theme),
                      const SizedBox(width: 10),
                      Text(
                        currency,
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    name,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (previousRate != null && previousRate != rate && !(currency == 'MLC' && rate == 0))
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    rate > previousRate!
                                        ? Icons.arrow_upward_rounded
                                        : Icons.arrow_downward_rounded,
                                    size: 16,
                                    color: rate > previousRate!
                                        ? AppColors.positiveColor
                                        : AppColors.negativeColor,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    '${rate > previousRate! ? '+' : '-'}${(rate - previousRate!).abs().toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: rate > previousRate!
                                          ? AppColors.positiveColor
                                          : AppColors.negativeColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            currency == 'MLC' && rate == 0
                                ? 'N/A'
                                : '${rate.toStringAsFixed(2)} CUP',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'por 1 $symbol',
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _currencyIcon(String currency, ThemeData theme) {
    final bgColor = theme.colorScheme.primaryContainer;
    final textColor = theme.colorScheme.primary;

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: Text(
          _currencySymbols[currency]?.take(2) ?? currency.take(2),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

// ─── SHIMMER CARD (Loading placeholder) ─────────────────────────────────────

class _ShimmerCard extends StatefulWidget {
  final ThemeData theme;
  const _ShimmerCard({required this.theme});

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final baseColor = theme.colorScheme.surfaceVariant;
    final highlightColor = theme.colorScheme.surface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _shimmerBox(34, 34, baseColor, highlightColor, borderRadius: 10),
                          const SizedBox(width: 10),
                          _shimmerBox(60, 16, baseColor, highlightColor),
                        ],
                      ),
                      const SizedBox(height: 6),
                      _shimmerBox(110, 12, baseColor, highlightColor),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _shimmerBox(80, 18, baseColor, highlightColor),
                      const SizedBox(height: 4),
                      _shimmerBox(50, 12, baseColor, highlightColor),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _shimmerBox(double w, double h, Color base, Color highlight, {double borderRadius = 6}) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (ctx, child) {
        return Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Color.lerp(base, highlight, (_animation.value + 1) / 3.0)!,
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        );
      },
    );
  }
}

// ─── EXTENSIONES ─────────────────────────────────────────────────────────────

extension IterableIndexed<T> on Iterable<T> {
  Iterable<R> mapIndexed<R>(R Function(int index, T element) f) {
    var index = 0;
    return map((element) => f(index++, element));
  }
}

extension StringTake on String {
  String take(int n) => length <= n ? this : substring(0, n);
}