// lib/app.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/rates_cubit.dart';
import 'package:tasas_eltoque/core/cubit/history_cubit.dart';
import 'package:tasas_eltoque/core/models/rate_model.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';
import 'package:tasas_eltoque/features/calculator/presentation/screens/calculator_screen.dart';
import 'package:tasas_eltoque/features/graph/presentation/screens/graph_screen.dart';
import 'package:tasas_eltoque/features/rates/presentation/screens/rates_screen.dart';
import 'package:tasas_eltoque/features/settings/presentation/screens/settings_screen.dart';

class TasasApp extends StatelessWidget {
  final ThemeCubit themeCubit;
  final LocalStorageService localStorage;

  const TasasApp({
    super.key,
    required this.themeCubit,
    required this.localStorage,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>.value(value: themeCubit),
        BlocProvider<RatesCubit>(
          create: (_) => RatesCubit(
            apiService: ApiService(),
            localStorage: localStorage,
          ),
        ),
        BlocProvider<HistoryCubit>(
          create: (_) => HistoryCubit(apiService: ApiService()),
        ),
      ],
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Tasas elTOQUE',
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: _HomeScreen(localStorage: localStorage),
          );
        },
      ),
    );
  }
}

// ─── HOME SCREEN con NavigationBar ───────────────────────────────────────────

class _HomeScreen extends StatefulWidget {
  final LocalStorageService localStorage;
  const _HomeScreen({super.key, required this.localStorage});

  @override
  State<_HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<_HomeScreen> {
  int _selectedIndex = 0;
  StreamSubscription<RatesState>? _ratesSub;
  StreamSubscription<ThemeMode>? _themeSub;
  RateModel? _lastRates;

  static final List<Widget> _screens = const [
    RatesScreen(),
    CalculatorScreen(),
    GraphScreen(),
    SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    final themeCubit = context.read<ThemeCubit>();
    WidgetService.onRefresh = () {
      context.read<RatesCubit>().fetchRates();
    };
    // Sincronizar datos del widget (post-frame porque el MethodChannel nativo
    // se registra después de que la Activity arranca y configureFlutterEngine se ejecuta)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetService.importWidgetData(widget.localStorage);
    });
    _ratesSub = context.read<RatesCubit>().stream.listen((state) {
      if (state is RatesLoaded) {
        _lastRates = state.data;
        WidgetService.updateWidget(state.data, isDark: themeCubit.isDark, apiKey: dotenv.env['API_KEY'] ?? '');
      }
    });
    _themeSub = themeCubit.stream.listen((_) {
      if (_lastRates != null) {
        WidgetService.updateWidget(_lastRates!, isDark: themeCubit.isDark);
      }
    });
  }

  @override
  void dispose() {
    _ratesSub?.cancel();
    _themeSub?.cancel();
    WidgetService.onRefresh = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeCubit = context.read<ThemeCubit>();

    return Scaffold(
      body: Column(
        children: [
          _buildAppBar(context, themeCubit),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: _screens,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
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
    );
  }

  Widget _buildAppBar(BuildContext context, ThemeCubit themeCubit) {
    final theme = Theme.of(context);
    final isDark = themeCubit.isDark;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo / Título con iconos de Flutter
              Flexible(
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.currency_exchange_rounded,
                          color: theme.colorScheme.primary,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'alTOQUE',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // Toggle oscuro/claro (parte superior derecha)
              InkWell(
                onTap: () => themeCubit.toggle(),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) {
                        return RotationTransition(
                          turns: Tween<double>(begin: 0.25, end: 0.0).animate(animation),
                          child: FadeTransition(opacity: animation, child: child),
                        );
                      },
                      child: Icon(
                        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                        key: ValueKey(isDark),
                        size: 20,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
