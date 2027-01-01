package com.example.app

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

data class Fila(
    val etiqueta: String,
    val valor: String,
    val cambio: String,
    val signo: Int,
)

data class Snapshot(val filas: List<Fila>, val actualizado: String)

/** Datos que comparten la app y los widgets. */
object WidgetData {
    const val PREFS = "widget_data"
    private const val BASE_URL = "https://altoque-api.devisisoft.com"
    private const val VIGENCIA_MS = 20 * 60 * 1000L
    private const val TIMEOUT_MS = 5000

    // BTC no se muestra: su valor no equivale al precio de un bitcoin.
    private val ORDEN = listOf(
        "USD", "EUR", "ZELLE", "MXN", "CAD", "CLA", "USDT_TRC20", "TRX",
    )
    private val ETIQUETAS = mapOf(
        "ZELLE" to "Zelle",
        "CLA" to "Clásica",
        "USDT_TRC20" to "USDT",
    )

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Tasas guardadas, con las monedas del usuario primero. */
    fun snapshot(context: Context): Snapshot? {
        val prefs = prefs(context)
        val json = prefs.getString("snapshot_json", null) ?: return null
        return try {
            val raiz = JSONObject(json)
            val tasas = raiz.getJSONArray("tasas")
            val porCodigo = (0 until tasas.length())
                .map { tasas.getJSONObject(it) }
                .associateBy { it.getString("moneda") }

            val favoritas = prefs.getString("widget_currencies", null)
                ?.split(",")
                ?.filter { it.isNotBlank() }
                ?: listOf("USD", "EUR", "ZELLE")

            val filas = (favoritas + ORDEN).distinct()
                .filter { it in ORDEN }
                .mapNotNull { codigo -> porCodigo[codigo]?.let { fila(codigo, it) } }

            if (filas.isEmpty()) null
            else Snapshot(filas, hora(raiz.optString("actualizado")))
        } catch (e: Exception) {
            null
        }
    }

    private fun fila(codigo: String, tasa: JSONObject): Fila {
        val nombre = ETIQUETAS[codigo] ?: codigo
        val valor = numero(tasa.getDouble("valor"))
        // Sin dato de ayer (Zelle) no hay cambio que mostrar: "=" sería inventarlo.
        if (tasa.isNull("variacion")) return Fila(nombre, valor, "", 0)
        val cambio = tasa.getDouble("variacion")
        val signo = if (cambio > 0) 1 else if (cambio < 0) -1 else 0
        val texto = when (signo) {
            1 -> "▲ ${numero(cambio)}"
            -1 -> "▼ ${numero(-cambio)}"
            else -> "="
        }
        return Fila(nombre, valor, texto, signo)
    }

    /** 970, 1,002.50, 54.19 */
    private fun numero(valor: Double): String =
        String.format(Locale.US, "%,.2f", valor).removeSuffix(".00")

    /** La hora de la tasa; con el día delante si no es de hoy. */
    private fun hora(iso: String): String = try {
        val fecha: Date = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US).parse(iso)!!
        val hoy = Calendar.getInstance()
        val dia = Calendar.getInstance().apply { time = fecha }
        val mismoDia = hoy.get(Calendar.YEAR) == dia.get(Calendar.YEAR) &&
            hoy.get(Calendar.DAY_OF_YEAR) == dia.get(Calendar.DAY_OF_YEAR)
        val patron = if (mismoDia) "HH:mm" else "d MMM"
        SimpleDateFormat(patron, Locale.forLanguageTag("es")).format(fecha)
    } catch (e: Exception) {
        ""
    }

    fun vencido(context: Context): Boolean =
        System.currentTimeMillis() - prefs(context).getLong("snapshot_at", 0L) > VIGENCIA_MS

    fun conError(context: Context): Boolean =
        prefs(context).getBoolean("last_fetch_error", false)

    fun configurado(context: Context): Boolean =
        !prefs(context).getString("api_key", null).isNullOrEmpty()

    /** Descarga las tasas. Bloquea: llamar fuera del hilo principal. */
    fun descargar(context: Context) {
        val prefs = prefs(context)
        val clave = prefs.getString("api_key", null)
        if (clave.isNullOrEmpty()) return
        val base = prefs.getString("base_url", null)?.takeIf { it.isNotBlank() } ?: BASE_URL

        var conexion: HttpURLConnection? = null
        try {
            conexion = URL("${base.trimEnd('/')}/v2/tasas").openConnection() as HttpURLConnection
            conexion.setRequestProperty("x-api-key", clave)
            conexion.connectTimeout = TIMEOUT_MS
            conexion.readTimeout = TIMEOUT_MS

            check(conexion.responseCode == 200) { "HTTP ${conexion.responseCode}" }
            val cuerpo = conexion.inputStream.bufferedReader().use { it.readText() }
            JSONObject(cuerpo).getJSONArray("tasas")

            prefs.edit()
                .putString("snapshot_json", cuerpo)
                .putLong("snapshot_at", System.currentTimeMillis())
                .putBoolean("last_fetch_error", false)
                .apply()
        } catch (e: Exception) {
            prefs.edit().putBoolean("last_fetch_error", true).apply()
        } finally {
            conexion?.disconnect()
        }
    }
}
