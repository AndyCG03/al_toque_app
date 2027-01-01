import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Identidad «Ida y vuelta, al toque».
class Marca {
  static const anil = Color(0xFF2340C4);
  static const anilOscuro = Color(0xFF182E96);
  static const mango = Color(0xFFFFB21A);
  static const tinta = Color(0xFF0E1430);
  static const arena = Color(0xFFF5F4F0);
  static const noche = Color(0xFF0A0F24);
}

/// Barras de Android con iconos legibles sobre el fondo de la app.
SystemUiOverlayStyle barrasSistema(ColorScheme c) {
  final iconos =
      c.brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconos,
    statusBarBrightness: c.brightness,
    systemNavigationBarColor: c.surface,
    systemNavigationBarIconBrightness: iconos,
    systemNavigationBarContrastEnforced: false,
  );
}

/// Colores propios que Material no contempla.
@immutable
class Tonos extends ThemeExtension<Tonos> {
  final Color sube;
  final Color baja;
  final Color aviso;

  const Tonos({required this.sube, required this.baja, required this.aviso});

  static const claro = Tonos(
    sube: Color(0xFF0A7250),
    baja: Color(0xFFBD332C),
    aviso: Color(0xFF8A5800),
  );

  static const oscuro = Tonos(
    sube: Color(0xFF45D6A2),
    baja: Color(0xFFFF8078),
    aviso: Color(0xFFFFC452),
  );

  @override
  Tonos copyWith({Color? sube, Color? baja, Color? aviso}) => Tonos(
        sube: sube ?? this.sube,
        baja: baja ?? this.baja,
        aviso: aviso ?? this.aviso,
      );

  @override
  Tonos lerp(Tonos? other, double t) => other == null
      ? this
      : Tonos(
          sube: Color.lerp(sube, other.sube, t)!,
          baja: Color.lerp(baja, other.baja, t)!,
          aviso: Color.lerp(aviso, other.aviso, t)!,
        );
}

extension TemaContexto on BuildContext {
  ColorScheme get colores => Theme.of(this).colorScheme;
  TextTheme get textos => Theme.of(this).textTheme;
  Tonos get tonos => Theme.of(this).extension<Tonos>()!;
}

/// Cifras de ancho fijo para que los valores no "bailen" al actualizarse.
const List<FontFeature> kCifras = [FontFeature.tabularFigures()];

class AppTheme {
  static ThemeData light() => _base(
        const ColorScheme(
          brightness: Brightness.light,
          primary: Marca.anil,
          onPrimary: Colors.white,
          primaryContainer: Color(0xFFE5E9FB),
          onPrimaryContainer: Marca.anilOscuro,
          secondary: Marca.mango,
          onSecondary: Marca.tinta,
          secondaryContainer: Color(0xFFE5E9FB),
          onSecondaryContainer: Marca.anilOscuro,
          error: Color(0xFFBD332C),
          onError: Colors.white,
          surface: Colors.white,
          onSurface: Marca.tinta,
          onSurfaceVariant: Color(0xFF575D76),
          surfaceContainerHighest: Color(0xFFECEBE6),
          outline: Color(0xFFC9C6BC),
          outlineVariant: Color(0xFFE6E3DA),
        ),
        Marca.arena,
        Tonos.claro,
      );

  static ThemeData dark() => _base(
        const ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF97A9FF),
          onPrimary: Marca.noche,
          primaryContainer: Color(0xFF222E68),
          onPrimaryContainer: Color(0xFFDDE2FF),
          secondary: Marca.mango,
          onSecondary: Marca.tinta,
          secondaryContainer: Color(0xFF222E68),
          onSecondaryContainer: Color(0xFFDDE2FF),
          error: Color(0xFFFF8078),
          onError: Marca.noche,
          surface: Color(0xFF131A37),
          onSurface: Color(0xFFF1F3FC),
          onSurfaceVariant: Color(0xFFA0A9C9),
          surfaceContainerHighest: Color(0xFF1C2549),
          outline: Color(0xFF3A4578),
          outlineVariant: Color(0xFF252F59),
        ),
        Marca.noche,
        Tonos.oscuro,
      );

  static ThemeData _base(ColorScheme c, Color fondo, Tonos tonos) {
    TextStyle estilo(double size, FontWeight peso, [Color? color]) => TextStyle(
          fontFamily: 'Manrope',
          fontSize: size,
          fontWeight: peso,
          color: color ?? c.onSurface,
          height: 1.25,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: fondo,
      extensions: [tonos],
      textTheme: TextTheme(
        displayLarge: estilo(44, FontWeight.w800).copyWith(letterSpacing: -1.5),
        displayMedium: estilo(34, FontWeight.w800).copyWith(letterSpacing: -1),
        headlineMedium:
            estilo(26, FontWeight.w800).copyWith(letterSpacing: -0.5),
        titleLarge: estilo(20, FontWeight.w700),
        titleMedium: estilo(16, FontWeight.w700),
        titleSmall: estilo(14, FontWeight.w700),
        bodyLarge: estilo(16, FontWeight.w500),
        bodyMedium: estilo(14, FontWeight.w500),
        bodySmall: estilo(12.5, FontWeight.w500, c.onSurfaceVariant),
        labelLarge: estilo(14, FontWeight.w700),
        labelMedium: estilo(12.5, FontWeight.w600, c.onSurfaceVariant),
        labelSmall: estilo(11.5, FontWeight.w600, c.onSurfaceVariant),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: fondo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: barrasSistema(c),
        titleTextStyle: estilo(18, FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primaryContainer,
        side: BorderSide(color: c.outlineVariant),
        labelStyle: estilo(13, FontWeight.w700),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.primaryContainer,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => estilo(
            11.5,
            s.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            s.contains(WidgetState.selected) ? c.primary : c.onSurfaceVariant,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected)
                ? c.primary
                : c.onSurfaceVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          textStyle: estilo(15, FontWeight.w800),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          textStyle: estilo(14, FontWeight.w700),
          side: BorderSide(color: c.outline),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
    );
  }
}
