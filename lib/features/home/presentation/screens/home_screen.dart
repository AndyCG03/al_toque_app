import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';
import 'package:tasas_eltoque/features/calculator/presentation/screens/calculator_screen.dart';
import 'package:tasas_eltoque/features/graph/presentation/screens/graph_screen.dart';
import 'package:tasas_eltoque/features/rates/presentation/screens/rates_screen.dart';
import 'package:tasas_eltoque/features/settings/presentation/screens/settings_screen.dart';
import 'package:tasas_eltoque/shared/brand_mark.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _pantallas = [
    RatesScreen(),
    CalculatorScreen(),
    GraphScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: (oscuro ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 10, 6),
                  child: Row(
                    children: [
                      const BrandMark(size: 30),
                      const SizedBox(width: 10),
                      const Logotipo(size: 22),
                      const Spacer(),
                      IconButton(
                        tooltip: oscuro ? 'Modo claro' : 'Modo oscuro',
                        onPressed: () => context.read<ThemeCubit>().elegir(
                              oscuro ? ThemeMode.light : ThemeMode.dark,
                            ),
                        icon: Icon(
                          oscuro
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: IndexedStack(index: _tab, children: _pantallas),
                ),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) {
              FocusScope.of(context).unfocus();
              setState(() => _tab = i);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.currency_exchange_outlined),
                selectedIcon: Icon(Icons.currency_exchange_rounded),
                label: 'Tasas',
              ),
              NavigationDestination(
                icon: Icon(Icons.calculate_outlined),
                selectedIcon: Icon(Icons.calculate_rounded),
                label: 'Calculadora',
              ),
              NavigationDestination(
                icon: Icon(Icons.show_chart_outlined),
                selectedIcon: Icon(Icons.show_chart_rounded),
                label: 'Gráfica',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings_rounded),
                label: 'Opciones',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
