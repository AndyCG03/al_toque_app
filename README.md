<p align="center">
  <img src="https://raw.githubusercontent.com/AndyCG03/andy_clemente_portfolio/main/public/projects/card-al-toque.webp" alt="Al Toque" width="100%">
</p>

<h1 align="center">Al Toque</h1>

<p align="center">Tasas de cambio del mercado informal en Cuba</p>

<p align="center">
  <a href="https://github.com/AndyCG03/api-altoque-nestjs"><b>API</b></a>
</p>

App Flutter que consume la API REST de **elTOQUE** para consultar tasas de cambio
(USD, EUR, MLC) en Cuba. Incluye calculadora de divisas, gráfica histórica y un
_widget_ nativo para la pantalla de inicio de Android.

## Funcionalidades

| Pantalla     | Descripción |
|--------------|-------------|
| **Tasas**    | Muestra USD, EUR y MLC en tarjetas con animación _shimmer_ mientras carga. Soporta _pull-to-refresh_ y muestra un badge "Caché" cuando los datos son locales. |
| **Calculadora** | Conversor entre CUP, USD, EUR y MLC usando las tasas en tiempo real. Soporta CUP→divisa, divisa→CUP y divisa→divisa (vía CUP como intermediario). |
| **Gráfica**  | Línea temporal histórica para 7, 30 o 90 días con _tooltip_ al tocar un punto (fecha + valor) y tarjeta de variación (valor inicial, final, cambio absoluto y porcentual). |
| **Opciones** | Toggle modo oscuro, botón refrescar tasas, limpiar caché local, información de la app y fuente de datos. |
| **Widget**   | Widget nativo Android que muestra USD/EUR/MLC horizontalmente con tema claro/oscuro, botón ↻ que actualiza las tasas sin abrir la app (visible solo cuando el widget mide ≥300dp). |

## Arquitectura

```
Dart (Flutter) ←→ MethodChannel ←→ Kotlin (Android)
```

- **State management:** BLoC (`flutter_bloc`) — `RatesCubit`, `HistoryCubit`, `ThemeCubit`
- **Caché local:** Hive (`cached_rates` y `theme_prefs`)
- **HTTP client:** Dio
- **Widget nativo:** `AppWidgetProvider` + `HttpURLConnection` para refresh independiente
- **Manejo de errores:** Todos los errores de red se traducen como _"No se pudo conectar con la API"_

### Flujo de datos del Widget

```
App inicia → fetchRates() → updateWidget() → MethodChannel → SharedPreferences → TasasWidgetProvider.onUpdate()
                                                                                             ↕
Tap ↻ en widget → TasasWidgetProvider.onReceive(REFRESH_ACTION) → HttpURLConnection → API → SharedPreferences → onUpdate()
```

El widget tiene su propio mecanismo de refresh que NO depende de la app. Usa `HttpURLConnection` en un `Thread` para llamar directamente a la API.

## Estructura del proyecto

```
lib/
├── main.dart                        # Entry point (Hive, dotenv, orientación)
├── app.dart                         # MaterialApp, navegación, listener del widget
├── core/
│   ├── cubit/
│   │   ├── history_cubit.dart       # Estado de datos históricos (gráfica)
│   │   └── rates_cubit.dart         # Estado de tasas actuales (fallback a caché)
│   ├── models/
│   │   ├── rate_model.dart          # Modelo RateModel (ECU→EUR en fromJson)
│   │   └── rate_model.g.dart        # TypeAdapter generado por hive_generator
│   ├── services/
│   │   ├── api_service.dart         # Dio client (fetchRates, fetchHistoricalRates, fetchVariation)
│   │   ├── local_storage_service.dart # Persistencia Hive de tasas
│   │   └── widget_service.dart      # MethodChannel para actualizar el widget
│   └── theme/
│       ├── app_theme.dart           # Temas Material 3 claro/oscuro
│       └── theme_cubit.dart         # Toggle tema, persistencia Hive
└── features/
    ├── calculator/presentation/screens/calculator_screen.dart
    ├── graph/presentation/screens/graph_screen.dart
    ├── rates/presentation/screens/rates_screen.dart
    └── settings/presentation/screens/settings_screen.dart

android/app/src/main/kotlin/com/example/app/
├── MainActivity.kt                  # MethodChannel, guardado en SharedPreferences
└── TasasWidgetProvider.kt           # AppWidgetProvider, refresh vía HttpURLConnection

android/app/src/main/res/
├── layout/widget_layout.xml         # Layout del widget (3 tasas + botón refresh)
└── xml/widget_info.xml              # Metadata: 180dp×40dp, resize horizontal
```

## Requisitos previos

- Flutter SDK ≥3.16.0
- Dart SDK ≥3.0.0
- JDK 17
- Dispositivo/emulador Android (API 21+)

## Configuración

### 1. Clonar e instalar dependencias

```bash
flutter pub get
```

### 2. Variables de entorno

Copia `.env.example` a `.env` y completa los valores:

```bash
cp .env.example .env
```

```
API_BASE_URL=https://altoque-api.devisisoft.com
API_KEY=tu_api_key_aqui
```

El `API_KEY` se envía como header `x-api-key` en todas las peticiones a la API.
Se guarda en las `SharedPreferences` de Android la primera vez que la app arranca
para que el widget pueda usarlo en sus llamadas independientes.

### 3. Regenerar código Hive (si modificas RateModel)

```bash
dart run build_runner build --delete-conflicting-outputs
```

## API

**Base URL:** `https://altoque-api.devisisoft.com`  
**Autenticación:** Header `x-api-key` con el token del `.env`

### Endpoints usados

| Endpoint | Método | Descripción |
|----------|--------|-------------|
| `/tasas` | GET | Tasas actuales (USD, EUR/ECU, MLC) |
| `/tasas/historial?moneda={CODIGO}&rango={dias}` | GET | Historial de una moneda (7/30/90 días) |
| `/tasas/variacion?moneda={CODIGO}&rango={dias}` | GET | Variación en el período |

### Mapeo ECU → EUR

La API guarda el Euro como `ECU` en los registros históricos pero el valor
corresponde al EUR. El mapeo se hace en dos niveles:

1. **Pantallas Tasas y Calculadora:** `RateModel.fromJson()` normaliza
   `ECU` → `EUR` al parsear la respuesta de `/tasas`.
2. **Pantalla Gráfica:** Al seleccionar EUR en el dropdown, se envía `ECU`
   como código de moneda a `/tasas/historial` (enviar `EUR` devuelve 400).

## Widget de Android

El widget se implementa de forma **nativa** (sin paquetes pub.dev) debido a
problemas de autenticación con pub.dev en el entorno de desarrollo.

### Características

- Muestra USD, EUR y MLC horizontalmente
- Fondo se adapta al tema claro/oscuro (blanco / `#1E1E1E`)
- Tocar el cuerpo del widget abre la app
- Botón ↻ que refresca las tasas **sin abrir la app** (llamada HTTP directa
  desde el `AppWidgetProvider`)
- El botón ↻ solo aparece cuando el widget mide ≥300dp (~4 celdas en el
  launcher). Se oculta con `View.GONE` en widgets angostos

### Cómo funciona el refresh independiente

```
Tap ↻ → PendingIntent.getBroadcast() → TasasWidgetProvider.onReceive()
  → Thread { HttpURLConnection GET /tasas }
  → Parsea JSON, guarda en SharedPreferences
  → Actualiza RemoteViews de todas las instancias
```

### Actualizaciones desde Flutter

Cuando la app está abierta y se obtienen tasas nuevas, o cuando el usuario
cambia el tema, Flutter envía los datos al widget vía `MethodChannel`:

```
Flutter → MethodChannel.invokeMethod("updateWidget", data)
  → MainActivity.saveWidgetData() → SharedPreferences
  → Broadcast a TasasWidgetProvider → RemoteViews update
```

## Build & Release

### Debug

```bash
flutter run
```

### Release firmado

```bash
flutter build appbundle --release --split-per-abi
flutter build apk --release --split-per-abi
```

La configuración de firma está en `android/key.properties` (no versionado) y
usa el keystore `android/app/release.keystore` (no versionado).
El `build.gradle.kts` aplica `signingConfigs.release` en el build type `release`.

`--split-per-abi` genera APKs separados por arquitectura (~17MB cada uno en
lugar de un FAT APK de ~48MB).

### ProGuard

`android/app/proguard-rules.pro` conserva todas las clases de `com.example.app.*`
(necesario para el widget provider y el MethodChannel).

```proguard
-keep class com.example.app.** { *; }
```

## Comandos de referencia

| Comando | Descripción |
|---------|-------------|
| `flutter pub get` | Instalar dependencias |
| `flutter analyze` | Análisis estático Dart |
| `flutter test` | Ejecutar tests |
| `flutter run` | Ejecutar en modo debug |
| `flutter build apk --release --split-per-abi` | APK release firmado |
| `flutter build appbundle --release` | AAB release firmado |
| `dart run build_runner build --delete-conflicting-outputs` | Regenerar código Hive |
| `flutter clean` | Limpiar builds anteriores |

## Decisiones técnicas

| Decisión | Razón |
|----------|-------|
| Widget nativo (sin `home_widget`) | pub.dev no accesible en el entorno; se implementó `AppWidgetProvider` + MethodChannel |
| `--split-per-abi` en release | Reduce el APK de 48MB a ~17MB |
| ECU→EUR en modelo y en llamada API | La API guarda EUR como ECU; el mapeo se hace al parsear y al construir la URL histórica |
| Refresh del widget con `HttpURLConnection` | Evita depender de Flutter para actualizar; el hilo en background es suficiente para un GET simple |
| `updatePeriodMillis=1800000` (30 min) | Balance entre frescura de datos y batería; el refresh manual es instantáneo |
| Estados de error genéricos ("No se pudo conectar con la API") | UX limpia; no se exponen detalles técnicos al usuario |

## Disclaimer

Esta app no está afiliada ni respaldada por elTOQUE. Los datos mostrados
provienen de su API pública y se presentan tal cual son servidos.

---

<p align="center">
  <sub>Desarrollado por <a href="https://andyclemente.com"><b>Andy Clemente Gago</b></a><br>
  <a href="https://andyclemente.com">andyclemente.com</a> · <a href="https://github.com/AndyCG03">GitHub</a> · <a href="https://www.linkedin.com/in/andy-clemente-gago/">LinkedIn</a></sub>
</p>
