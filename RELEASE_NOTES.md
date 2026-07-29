# Tasas elTOQUE 1.2.2

Versión actual: `1.2.2+6`

## Resumen

Tasas elTOQUE es una app Flutter para consultar y seguir las tasas de cambio de elTOQUE en Cuba. La aplicación centraliza la consulta de tasas actuales, conversión de divisas, histórico de variaciones y un widget nativo para Android que permite ver y actualizar datos desde la pantalla de inicio.

## Funcionalidades

### 1. Pantalla de tasas

- Muestra las tasas actuales de `USD`, `EUR` y `MLC`.
- Usa tarjetas visuales con estado de carga.
- Soporta actualización manual con pull to refresh.
- Indica cuando los datos provienen de caché local.
- Muestra la última actualización disponible.
- Presenta el estado de conexión y errores de forma controlada.

### 2. Calculadora de divisas

- Convierte entre `CUP`, `USD`, `EUR` y `MLC`.
- Permite conversiones:
- `CUP -> divisa`
- `divisa -> CUP`
- `divisa -> divisa` usando `CUP` como intermediario
- Ajusta automáticamente las monedas disponibles según las tasas cargadas.
- Incluye selector visual y botón para intercambiar monedas.

### 3. Gráfica histórica

- Muestra la evolución histórica de las tasas.
- Permite consultar rangos de `7`, `30` y `90` días.
- Incluye tooltip con fecha y valor al tocar puntos.
- Presenta variación absoluta y porcentual.
- Muestra datos en caché cuando no hay conexión.

### 4. Opciones

- Permite cambiar entre modo claro y oscuro.
- Muestra el estado de caché local.
- Incluye nota informativa sobre la referencia de `MLC`.
- Mantiene la sección de información y disclaimer de la app.

### 5. Widget nativo de Android

- Widget nativo sin dependencias de widgets de terceros.
- Muestra `USD`, `EUR` y `MLC` directamente en la pantalla de inicio.
- Soporta tema claro y oscuro.
- Incluye botón de refresco en la cabecera.
- El botón actualiza las tasas sin abrir la app.
- El widget usa la misma fuente de datos y lógica de actualización que la app.
- Muestra tendencia por moneda con dirección y diferencia cuando la API la entrega.

## Arquitectura

- Flutter + BLoC para estado de la app.
- Hive para caché local.
- Dio para las peticiones HTTP dentro de Flutter.
- `MethodChannel` para comunicación Flutter <-> Android.
- `AppWidgetProvider` en Kotlin para el widget nativo.
- `HttpURLConnection` para refresco independiente del widget.

## Cambios destacados de esta versión

- Se estabilizó la lógica del widget grande de Android.
- Se alineó el refresh del widget con el comportamiento del widget resumen.
- Se agregó visualización de tendencia en el widget usando la información de la API.
- Se mejoró el texto informativo en Opciones.
- Se mantuvo la compatibilidad con caché local y modo oscuro.

## Recomendación para GitHub Releases

Texto sugerido para pegar en el release:

> Tasas elTOQUE `1.2.2` mejora la experiencia de consulta de tasas con una interfaz más estable, soporte offline y un widget nativo de Android más confiable. Esta versión incluye cálculo de divisas, histórico de tasas, modo oscuro, caché local y tendencias visibles en el widget cuando la API las provee.

### Highlights recomendados

- Widget nativo de Android con refresh independiente.
- Tendencia por moneda basada en la respuesta de la API.
- Caché local para uso offline.
- Calculadora de divisas entre `CUP`, `USD`, `EUR` y `MLC`.
- Gráfica histórica con rangos de tiempo.
- Modo oscuro/claro.

### Notas de publicación recomendadas

- Requiere configurar `.env` con `API_BASE_URL` y `API_KEY`.
- El widget depende de la configuración guardada por la app.
- El valor de `MLC` puede presentar pequeñas variaciones respecto a la publicación principal.
- Recomendado distribuir `AAB` para Play Store o `APK` separado por ABI para instalación directa.

## Changelog breve

- Mejoras en el widget de Android.
- Tendencias visibles en tasas.
- Ajustes de texto y estabilidad en la pantalla de opciones.
- Conservación del flujo offline y caché.

## Disclaimer

Esta app no está afiliada ni respaldada por elTOQUE. Los datos se muestran tal como llegan desde su API pública.
