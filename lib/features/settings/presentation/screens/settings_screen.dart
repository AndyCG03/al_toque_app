import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/rates_cubit.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Opciones', style: theme.textTheme.displaySmall),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Apariencia'),
          const SizedBox(height: 10),
          _buildThemeToggle(context),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Datos'),
          const SizedBox(height: 10),
          _buildCacheInfo(context),
          const SizedBox(height: 10),
          _buildMlcNote(context),
          const SizedBox(height: 24),
          _buildSectionTitle(context, 'Acerca de'),
          const SizedBox(height: 10),
          _buildAboutCard(context),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Text(
      title.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildThemeToggle(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<ThemeCubit, dynamic>(
      builder: (context, state) {
        final themeCubit = context.read<ThemeCubit>();
        final isDark = themeCubit.isDark;

        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 14),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Modo oscuro', style: theme.textTheme.titleSmall),
                        Text(
                          isDark ? 'Activado' : 'Desactivado',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ],
                ),
                Switch(
                  value: isDark,
                  onChanged: (_) => themeCubit.toggle(),
                  activeColor: theme.colorScheme.primary,
                  activeTrackColor: theme.colorScheme.primaryContainer,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCacheInfo(BuildContext context) {
    final theme = Theme.of(context);

    return BlocBuilder<RatesCubit, RatesState>(
      builder: (context, state) {
        String cacheStatus = 'Sin datos en caché';
        String cacheDate = '';

        if (state is RatesLoaded) {
          cacheStatus = 'Datos disponibles offline';
          cacheDate = 'Última actualización: ${state.data.date} ${state.data.timeFormatted}';
        } else if (state is RatesError && state.cachedData != null) {
          cacheStatus = 'Datos en caché (sin conexión)';
          cacheDate = 'Última actualización: ${state.cachedData!.date} ${state.cachedData!.timeFormatted}';
        }

        return Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Icon(
                  Icons.storage_rounded,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(cacheStatus, style: theme.textTheme.titleSmall),
                    if (cacheDate.isNotEmpty)
                      Text(cacheDate, style: theme.textTheme.labelSmall),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMlcNote(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        'La referencia de MLC puede variar ligeramente respecto a la publicación principal delTOQUE.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildAboutCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.currency_exchange_rounded,
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tasas elTOQUE', style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis),
                      Text('v1.2.2', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Text(
              'Fuente de datos',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Las tasas se obtienen de la API de elTOQUE, que extrae datos de ofertas '
                  'de compra y venta en el mercado informal.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Text(
              'Datos referenciales',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Los valores mostrados son referenciales y no constituyen una oferta '
                  'de compra o venta. elTOQUE no es responsable del uso que hagas de estos datos.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),
            Text(
              'Desarrollado por Ing. Andy Clemente',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}