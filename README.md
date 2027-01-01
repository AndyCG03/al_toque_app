<p align="center">
  <img src="https://raw.githubusercontent.com/AndyCG03/andy_clemente_portfolio/main/public/projects/card-al-toque.webp" alt="Al Toque" width="100%">
</p>

<h1 align="center">Al Toque</h1>

<p align="center">Tasas de cambio del mercado informal en Cuba</p>

<p align="center">
  <a href="https://github.com/AndyCG03/api-altoque-nestjs"><b>API</b></a>
</p>

App Flutter que muestra las tasas de cambio de Cuba con datos de **elTOQUE**:
mercado informal, BCC, bancos y CADECA, con calculadora, histórico y widgets
de Android.

## Funcionalidades

| Pantalla | Qué hace |
|---|---|
| **Introducción** | En la primera apertura: qué es, elegir monedas, añadir widget y tema. |
| **Tasas** | Tus monedas en grande y todas las demás (USD, EUR, MXN, CAD, Clásica, Zelle, USDT, TRX y BTC) con su cambio frente a ayer. Pestaña de oficial y bancos. Compartir como imagen o texto. |
| **Detalle** | Histórico, comparación con BCC, bancos y CADECA, y cambios rápidos. |
| **Calculadora** | Entre todas las monedas, a tasa informal u oficial. |
| **Gráfica** | 7, 30 y 90 días, con mínimo, máximo y variación. |
| **Opciones** | Tema, orden de tus monedas, widgets y repetir la introducción. |
| **Widgets** | Lista y franja compacta, ambos redimensionables. Se actualizan solos cada 30 minutos y al tocar ↻. |

Funciona sin conexión con lo último guardado.

## Identidad

**«Ida y vuelta, al toque»**: dos flechas que forman un cambio continuo y un
punto en el centro.

| Color | Uso |
|---|---|
| Añil `#2340C4` | Marca e icono |
| Mango `#FFB21A` | Acento y el «toque» |
| Arena `#F5F4F0` / Noche `#0A0F24` | Fondo claro / oscuro |

Tipografía [Manrope](https://github.com/googlefonts/manrope) (licencia OFL, en
`assets/fonts/`). Logo vectorial en `assets/brand/`.

## Estructura

```
lib/
├── core/        # modelos, servicios, estado y tema
├── features/    # onboarding, home, rates, calculator, graph, settings
└── shared/      # marca, gráfica y componentes comunes

android/app/src/main/kotlin/com/example/app/
├── MainActivity.kt                 # canal con Flutter
├── WidgetData.kt                   # datos y descarga de los widgets
├── BaseTasasWidget.kt              # tema y comportamiento común
├── TasasWidgetProvider.kt          # widget de lista
└── TasasSummaryWidgetProvider.kt   # widget compacto
```

## Configuración

Crea un archivo `.env` en la raíz (no se versiona):

```
API_BASE_URL=https://altoque-api.devisisoft.com
API_KEY=tu_clave
```

La app y los widgets consultan [la API de alTOQUE](https://github.com/AndyCG03/api-altoque-nestjs)
(`/v2/tasas`, `/v2/historico`, `/v2/tasas-formales`); el token de elTOQUE vive
solo en el servidor.

## Desarrollo

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Publicación

Requiere Flutter 3.44 o superior, JDK 17, `android/key.properties` y el keystore
(ninguno se versiona).

```bash
flutter build apk --release --split-per-abi
```

`--split-per-abi` es obligatorio para actualizar instalaciones anteriores: sus
`versionCode` llevan el prefijo por arquitectura.

## Disclaimer

Esta app no está afiliada ni respaldada por elTOQUE. Los datos mostrados
provienen de su API pública y se presentan tal cual son servidos.

---

<p align="center">
  <sub>Desarrollado por <a href="https://andyclemente.com"><b>Andy Clemente Gago</b></a><br>
  <a href="https://andyclemente.com">andyclemente.com</a> · <a href="https://github.com/AndyCG03">GitHub</a> · <a href="https://www.linkedin.com/in/andy-clemente-gago/">LinkedIn</a></sub>
</p>
