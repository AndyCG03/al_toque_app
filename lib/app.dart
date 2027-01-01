import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tasas_eltoque/core/config.dart';
import 'package:tasas_eltoque/core/cubit/market_cubit.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/services/api_service.dart';
import 'package:tasas_eltoque/core/services/local_storage_service.dart';
import 'package:tasas_eltoque/core/services/widget_service.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';
import 'package:tasas_eltoque/features/home/presentation/screens/home_screen.dart';
import 'package:tasas_eltoque/features/onboarding/presentation/screens/onboarding_screen.dart';

class TasasApp extends StatelessWidget {
  final LocalStorageService storage;
  final ApiService? api;

  const TasasApp({super.key, required this.storage, this.api});

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: storage,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit(storage)),
          BlocProvider(create: (_) => PrefsCubit(storage)),
          BlocProvider(
            lazy: false,
            create: (_) => MarketCubit(
              api: api ?? ApiService(),
              storage: storage,
            )..cargar(),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, tema) => MaterialApp(
            debugShowCheckedModeBanner: false,
            title: kAppName,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: tema,
            locale: const Locale('es'),
            supportedLocales: const [Locale('es')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
              value: barrasSistema(Theme.of(context).colorScheme),
              child: child!,
            ),
            home: const _Raiz(),
          ),
        ),
      ),
    );
  }
}

/// Decide entre introducción e inicio y mantiene los widgets al día.
class _Raiz extends StatefulWidget {
  const _Raiz();

  @override
  State<_Raiz> createState() => _RaizState();
}

class _RaizState extends State<_Raiz> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sincronizar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(context.read<MarketCubit>().alVolver());
    }
  }

  void _sincronizar() {
    if (!mounted) return;
    final market = context.read<MarketCubit>();
    unawaited(WidgetService.sync(
      snapshot: market.snapshot,
      snapshotAt: market.snapshotAt,
      favoritas: context.read<PrefsCubit>().state.favoritas,
      tema: context.read<ThemeCubit>().state.name,
      apiKey: AppConfig.apiKey,
      baseUrl: AppConfig.baseUrl,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<MarketCubit, MarketState>(
          listenWhen: (a, b) => a.mercado != b.mercado,
          listener: (_, __) => _sincronizar(),
        ),
        BlocListener<PrefsCubit, Prefs>(
          listenWhen: (a, b) => a.favoritas != b.favoritas,
          listener: (_, __) => _sincronizar(),
        ),
        BlocListener<ThemeCubit, ThemeMode>(
          listener: (_, __) => _sincronizar(),
        ),
      ],
      child: BlocBuilder<PrefsCubit, Prefs>(
        buildWhen: (a, b) => a.introVista != b.introVista,
        builder: (context, prefs) =>
            prefs.introVista ? const HomeScreen() : const OnboardingScreen(),
      ),
    );
  }
}
