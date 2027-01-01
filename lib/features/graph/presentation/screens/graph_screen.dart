import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/shared/history_chart.dart';
import 'package:tasas_eltoque/shared/ui.dart';

class GraphScreen extends StatefulWidget {
  const GraphScreen({super.key});

  @override
  State<GraphScreen> createState() => _GraphScreenState();
}

class _GraphScreenState extends State<GraphScreen> {
  String? _codigo;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MarketCubit>().state;
    final favoritas = context.watch<PrefsCubit>().state.favoritas;
    final codigos = [
      ...favoritas,
      for (final m in kInformales)
        if (!favoritas.contains(m.codigo)) m.codigo,
    ];
    final codigo = _codigo ?? codigos.first;

    return RefreshIndicator(
      onRefresh: () => context.read<MarketCubit>().actualizar(forzar: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final c in codigos)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(monedaDe(c).corto),
                      selected: c == codigo,
                      onSelected: (_) => setState(() => _codigo = c),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PanelHistorico(historico: state.historico, codigo: codigo),
          const NotaFuente(),
        ],
      ),
    );
  }
}
