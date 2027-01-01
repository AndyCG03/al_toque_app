import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/config.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';
import 'package:tasas_eltoque/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:tasas_eltoque/shared/brand_mark.dart';
import 'package:tasas_eltoque/shared/ui.dart';
import 'package:tasas_eltoque/shared/widget_pinner.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<ThemeCubit>().state;
    final favoritas = context.watch<PrefsCubit>().state.favoritas;
    final prefs = context.read<PrefsCubit>();
    final disponibles = [
      for (final m in kInformales)
        if (!favoritas.contains(m.codigo)) m,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        const TituloSeccion('Apariencia'),
        SegmentedButton<ThemeMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
            ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
            ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
          ],
          selected: {tema},
          onSelectionChanged: (s) => context.read<ThemeCubit>().elegir(s.first),
        ),
        const TituloSeccion('Mis monedas'),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: favoritas.length,
                onReorderItem: prefs.mover,
                itemBuilder: (context, i) {
                  final codigo = favoritas[i];
                  return ListTile(
                    key: ValueKey(codigo),
                    leading: MonedaBadge(codigo, size: 36),
                    title: Text(monedaDe(codigo).corto,
                        style: context.textos.titleSmall),
                    subtitle: Text(i == 0 ? 'Principal' : 'En portada'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (favoritas.length > 1)
                          IconButton(
                            tooltip: 'Quitar',
                            onPressed: () => prefs.alternar(codigo),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ReorderableDragStartListener(
                          index: i,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Icons.drag_handle_rounded),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              if (disponibles.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final m in disponibles)
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 16),
                          label: Text(m.corto),
                          onPressed: () => prefs.alternar(m.codigo),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
          child: Text(
            'Arrastra para ordenar. La primera es la grande, y los widgets usan '
            'este mismo orden.',
            style: context.textos.bodySmall,
          ),
        ),
        const TituloSeccion('Widgets'),
        const BotonesWidget(),
        const TituloSeccion('General'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.auto_stories_outlined),
                title: const Text('Ver la introducción'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const OnboardingScreen(repaso: true),
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined),
                title: const Text('Borrar datos guardados'),
                subtitle: const Text('Y volver a descargarlos'),
                onTap: () async {
                  final mensajero = ScaffoldMessenger.of(context);
                  await context.read<MarketCubit>().borrarCache();
                  mensajero.showSnackBar(
                    const SnackBar(content: Text('Datos actualizados')),
                  );
                },
              ),
            ],
          ),
        ),
        const TituloSeccion('Acerca de'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const BrandMark(size: 64, insignia: true),
                const SizedBox(height: 10),
                const Logotipo(size: 24),
                Text('Versión $kAppVersion', style: context.textos.bodySmall),
                const SizedBox(height: 12),
                Text(
                  'Datos: elTOQUE (tasas.eltoque.com). alTOQUE es una app '
                  'independiente, sin afiliación con elTOQUE ni con entidades '
                  'financieras. Los valores son de referencia.',
                  textAlign: TextAlign.center,
                  style: context.textos.bodySmall,
                ),
                const SizedBox(height: 12),
                Text('Desarrollado por Ing. Andy Clemente',
                    style: context.textos.labelMedium),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
