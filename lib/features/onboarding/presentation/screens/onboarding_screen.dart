import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:tasas_eltoque/core/cubit/prefs_cubit.dart';
import 'package:tasas_eltoque/core/models/currency.dart';
import 'package:tasas_eltoque/core/theme/app_theme.dart';
import 'package:tasas_eltoque/core/theme/theme_cubit.dart';
import 'package:tasas_eltoque/shared/brand_mark.dart';
import 'package:tasas_eltoque/shared/widget_pinner.dart';

/// Presentación de la primera apertura: qué es, de dónde salen los datos,
/// qué monedas seguir y cómo tenerlas en la pantalla de inicio.
class OnboardingScreen extends StatefulWidget {
  /// Abierta desde Opciones: al terminar vuelve atrás.
  final bool repaso;

  const OnboardingScreen({super.key, this.repaso = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _paginas = 4;

  final _controller = PageController();
  int _pagina = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _ir(int pagina) => _controller.animateToPage(
        pagina,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );

  void _terminar() {
    context.read<PrefsCubit>().terminarIntro();
    if (widget.repaso) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ultima = _pagina == _paginas - 1;

    return PopScope(
      canPop: _pagina == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _ir(_pagina - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ultima
                      ? null
                      : TextButton(
                          onPressed: _terminar,
                          child: const Text('Saltar'),
                        ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (p) => setState(() => _pagina = p),
                  children: const [
                    _Bienvenida(),
                    _Fuentes(),
                    _Monedas(),
                    _Listo(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    Semantics(
                      label: 'Paso ${_pagina + 1} de $_paginas',
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _paginas; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: i == _pagina ? 22 : 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: i == _pagina
                                    ? Marca.mango
                                    : context.colores.outline,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: ultima ? _terminar : () => _ir(_pagina + 1),
                        child: Text(
                          ultima
                              ? (widget.repaso ? 'Listo' : 'Empezar')
                              : 'Siguiente',
                        ),
                      ),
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
}

/// Estructura común: ilustración, título, texto y contenido.
class _Pagina extends StatelessWidget {
  final Widget ilustracion;
  final String titulo;
  final String texto;
  final Widget? child;

  const _Pagina({
    required this.ilustracion,
    required this.titulo,
    required this.texto,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ilustracion,
              const SizedBox(height: 28),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: context.textos.headlineMedium,
              ),
              const SizedBox(height: 12),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: context.textos.bodyLarge!
                    .copyWith(color: context.colores.onSurfaceVariant),
              ),
              if (child != null) ...[const SizedBox(height: 24), child!],
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bienvenida extends StatelessWidget {
  const _Bienvenida();

  @override
  Widget build(BuildContext context) {
    return const _Pagina(
      ilustracion: Column(
        children: [
          BrandMark(size: 132, insignia: true),
          SizedBox(height: 18),
          Logotipo(size: 34),
        ],
      ),
      titulo: 'Las tasas de Cuba, al toque',
      texto: 'Cuánto está el dólar, el euro o Zelle hoy, sin dar vueltas.',
    );
  }
}

class _Fuentes extends StatelessWidget {
  const _Fuentes();

  @override
  Widget build(BuildContext context) {
    Widget bloque(IconData icono, String titulo, String detalle) => Card(
          child: ListTile(
            leading: Icon(icono, color: context.colores.primary),
            title: Text(titulo, style: context.textos.titleSmall),
            subtitle: Text(detalle),
          ),
        );

    return _Pagina(
      ilustracion: const BrandMark(size: 64),
      titulo: 'La calle y los bancos',
      texto: 'Los datos vienen de elTOQUE y son de referencia. alTOQUE es una '
          'app independiente.',
      child: Column(
        children: [
          bloque(Icons.storefront_outlined, 'Mercado informal',
              'Divisas, Zelle, Clásica y cripto, con su cambio frente a ayer.'),
          const SizedBox(height: 8),
          bloque(Icons.account_balance_outlined, 'Oficial y bancos',
              'BCC, BPA, BANDEC, BANMET y CADECA.'),
          const SizedBox(height: 8),
          bloque(Icons.show_chart_rounded, 'Histórico y calculadora',
              'Hasta 90 días, y funciona con lo último guardado.'),
        ],
      ),
    );
  }
}

class _Monedas extends StatelessWidget {
  const _Monedas();

  @override
  Widget build(BuildContext context) {
    final favoritas = context.watch<PrefsCubit>().state.favoritas;

    return _Pagina(
      ilustracion: const Icon(Icons.star_rounded, size: 64, color: Marca.mango),
      titulo: '¿Qué monedas sigues?',
      texto: 'Irán arriba y en los widgets. La primera que elijas será la '
          'grande.',
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final m in kInformales)
            FilterChip(
              label: Text(
                favoritas.contains(m.codigo)
                    ? '${favoritas.indexOf(m.codigo) + 1} · ${m.corto}'
                    : m.corto,
              ),
              selected: favoritas.contains(m.codigo),
              onSelected: (_) =>
                  context.read<PrefsCubit>().alternar(m.codigo),
            ),
        ],
      ),
    );
  }
}

class _Listo extends StatelessWidget {
  const _Listo();

  @override
  Widget build(BuildContext context) {
    final tema = context.watch<ThemeCubit>().state;

    return _Pagina(
      ilustracion: const _MuestraWidget(),
      titulo: 'Sin abrir la app',
      texto: 'Pon un widget en tu pantalla de inicio. Se actualiza solo.',
      child: Column(
        children: [
          const BotonesWidget(),
          const SizedBox(height: 20),
          Text('Apariencia', style: context.textos.labelMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistema')),
              ButtonSegment(value: ThemeMode.light, label: Text('Claro')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Oscuro')),
            ],
            selected: {tema},
            onSelectionChanged: (s) =>
                context.read<ThemeCubit>().elegir(s.first),
          ),
        ],
      ),
    );
  }
}

/// Dibujo del widget, sin valores para no confundir con datos reales.
class _MuestraWidget extends StatelessWidget {
  const _MuestraWidget();

  @override
  Widget build(BuildContext context) {
    final favoritas =
        context.watch<PrefsCubit>().state.favoritas.take(3).toList();

    return ExcludeSemantics(
      child: Container(
        width: 250,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.colores.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: context.colores.outlineVariant),
        ),
        child: Column(
          children: [
            const Row(
              children: [
                BrandMark(size: 20),
                SizedBox(width: 6),
                Logotipo(size: 14),
              ],
            ),
            for (final codigo in favoritas)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Text(monedaDe(codigo).corto,
                        style: context.textos.titleSmall),
                    const Spacer(),
                    Container(
                      width: 54,
                      height: 10,
                      decoration: BoxDecoration(
                        color: context.colores.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
