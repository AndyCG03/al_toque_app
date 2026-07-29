package com.example.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

class TasasWidgetProvider : AppWidgetProvider() {

    companion object {
        const val REFRESH_ACTION = "com.example.app.REFRESH_WIDGET"
        const val PREFS_NAME = "widget_data"

        private val COLOR_MAP = mapOf(
            "blue" to Pair(Color.parseColor("#1565C0"), Color.parseColor("#64B5F6")),
            "green" to Pair(Color.parseColor("#2E7D32"), Color.parseColor("#66BB6A")),
            "red" to Pair(Color.parseColor("#C62828"), Color.parseColor("#EF5350")),
            "orange" to Pair(Color.parseColor("#E65100"), Color.parseColor("#FF8A65")),
            "teal" to Pair(Color.parseColor("#00695C"), Color.parseColor("#4DB6AC")),
            "purple" to Pair(Color.parseColor("#6A1B9A"), Color.parseColor("#AB47BC")),
        )

        fun getWidgetAccentColor(context: Context, isDark: Boolean): Int {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val saved = prefs.getString("widget_color", "blue") ?: "blue"
            val pair = COLOR_MAP[saved] ?: COLOR_MAP["blue"]!!
            return if (isDark) pair.second else pair.first
        }

        // A partir de este alto (dp) se considera que el widget está en su
        // variante de 2 filas y hay espacio para mostrar la tendencia.
        // Con minHeight=40dp (1 fila) y maxResizeHeight=110dp (2 filas)
        // definidos en widget_info.xml, 70dp cae justo entre ambos casos.
        const val TREND_HEIGHT_THRESHOLD_DP = 70f
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == REFRESH_ACTION) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, TasasWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            showLoadingState(context, manager, ids)
            Thread { fetchAndUpdateRates(context, manager, ids) }.start()
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        appWidgetIds.forEach { id ->
            updateWidgetView(context, appWidgetManager, id)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        // No hace falta guardar nada: cuando el usuario redimensiona,
        // simplemente volvemos a pintar leyendo el alto actual en vivo.
        updateWidgetView(context, appWidgetManager, appWidgetId)
    }

    /**
     * Alto actual real del widget (dp), leído directamente de las opciones
     * que mantiene el sistema para este appWidgetId — no hace falta cachear
     * nada nosotros mismos, esto siempre refleja el tamaño vigente.
     */
    private fun getHeightDp(appWidgetManager: AppWidgetManager, appWidgetId: Int): Float {
        val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
        val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
        return if (minHeight > 0) minHeight.toFloat() else 40f
    }

    private fun showLoadingState(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isDark = prefs.getBoolean("is_dark", false)
        val lastUsd = prefs.getString("usd", "...") ?: "..."
        val lastEur = prefs.getString("eur", "...") ?: "..."
        val lastMlc = prefs.getString("mlc", "...") ?: "..."
        appWidgetIds.forEach { id ->
            buildWidgetView(context, appWidgetManager, id, lastUsd, lastEur, lastMlc, isDark, isRefreshing = true)
        }
    }

    private fun buildWidgetView(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        usdText: String,
        eurText: String,
        mlcText: String,
        isDark: Boolean,
        isRefreshing: Boolean = false,
        isError: Boolean = false
    ) {
        val views = RemoteViews(context.packageName, R.layout.widget_layout)

        // Un solo color para todo el widget: ya no existe un panel
        // "currency_card" con un tono de superficie distinto.
        val bgColor = if (isDark) Color.parseColor("#1E1E1E") else Color.WHITE
        val textColor = if (isDark) Color.WHITE else Color.parseColor("#212121")
        val accentColor = getWidgetAccentColor(context, isDark)
        val errorColor = Color.parseColor("#C62828")

        views.setInt(R.id.widget_root, "setBackgroundColor", bgColor)
        views.setTextColor(R.id.label_usd, accentColor)
        views.setTextColor(R.id.label_eur, accentColor)
        views.setTextColor(R.id.label_mlc, accentColor)
        views.setTextColor(R.id.tv_usd, textColor)
        views.setTextColor(R.id.tv_eur, textColor)
        views.setTextColor(R.id.tv_mlc, textColor)
        views.setTextColor(R.id.widget_refresh, if (isError) errorColor else accentColor)

        views.setTextViewText(R.id.label_usd, "USD")
        views.setTextViewText(R.id.label_eur, "EUR")
        views.setTextViewText(R.id.label_mlc, "MLC")
        views.setTextViewText(R.id.tv_usd, usdText)
        views.setTextViewText(R.id.tv_eur, eurText)
        views.setTextViewText(R.id.tv_mlc, mlcText)
        views.setTextViewText(R.id.widget_refresh, if (isError) "!" else "\u21bb")

        // Tendencia: solo se llena/muestra si hay espacio (2 filas).
        val showTrend = getHeightDp(appWidgetManager, appWidgetId) >= TREND_HEIGHT_THRESHOLD_DP
        views.setViewVisibility(R.id.tv_trend_usd, if (showTrend) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.tv_trend_eur, if (showTrend) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.tv_trend_mlc, if (showTrend) View.VISIBLE else View.GONE)
        if (showTrend) {
            views.setTextViewText(R.id.tv_trend_usd, trendText(context, "USD"))
            views.setTextViewText(R.id.tv_trend_eur, trendText(context, "EUR"))
            views.setTextViewText(R.id.tv_trend_mlc, trendText(context, "MLC"))
            views.setTextColor(R.id.tv_trend_usd, trendColor(context, "USD", textColor))
            views.setTextColor(R.id.tv_trend_eur, trendColor(context, "EUR", textColor))
            views.setTextColor(R.id.tv_trend_mlc, trendColor(context, "MLC", textColor))
        }

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            context,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, openPi)

        val refreshIntent = Intent(context, TasasWidgetProvider::class.java).apply {
            action = REFRESH_ACTION
        }
        val refreshPi = PendingIntent.getBroadcast(
            context,
            1,
            refreshIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_refresh, refreshPi)
        views.setOnClickPendingIntent(R.id.widget_refresh_container, refreshPi)

        // Refresh: mismo mecanismo que el widget resumen (ProgressBar nativo
        // en vez del ícono con rotación manual).
        views.setViewVisibility(R.id.widget_refresh, if (isRefreshing) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.widget_refresh_progress, if (isRefreshing) View.VISIBLE else View.GONE)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun trendText(context: Context, currency: String): String {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("trend_$currency", null).orEmpty()
        if (raw.isBlank()) return ""

        val direction = raw.substringBefore("|", "")
        val difference = raw.substringAfter("|", "").toDoubleOrNull() ?: return ""

        val arrow = when (direction) {
            "subida" -> "\u2197"
            "bajada" -> "\u2198"
            else -> ""
        }
        if (arrow.isEmpty()) return ""

        val sign = if (direction == "subida") "+" else "-"
        return "$arrow $sign${String.format(Locale.US, "%.2f", difference)}"
    }

    private fun trendColor(context: Context, currency: String, fallbackColor: Int): Int {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("trend_$currency", null).orEmpty()
        val direction = raw.substringBefore("|", "")
        return when (direction) {
            "subida" -> Color.parseColor("#2E7D32") // verde
            "bajada" -> Color.parseColor("#C62828") // rojo
            else -> fallbackColor
        }
    }

    private fun updateWidgetView(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val usd = prefs.getString("usd", "...") ?: "..."
        val eur = prefs.getString("eur", "...") ?: "..."
        val mlc = prefs.getString("mlc", "...") ?: "..."
        val isDark = prefs.getBoolean("is_dark", false)
        val isError = hasRecentError(prefs)
        buildWidgetView(context, appWidgetManager, appWidgetId, usd, eur, mlc, isDark, isError = isError)
    }

    private fun fetchAndUpdateRates(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        try {
            val apiKey = prefs.getString("api_key", "") ?: ""
            if (apiKey.isEmpty()) {
                val isDark = prefs.getBoolean("is_dark", false)
                val lastUsd = prefs.getString("usd", "...") ?: "..."
                val lastEur = prefs.getString("eur", "...") ?: "..."
                val lastMlc = prefs.getString("mlc", "...") ?: "..."
                appWidgetIds.forEach { id ->
                    buildWidgetView(context, appWidgetManager, id, lastUsd, lastEur, lastMlc, isDark)
                }
                return
            }

            val baseUrl = prefs.getString("base_url", null)?.takeIf { it.isNotBlank() }
                ?: "https://altoque-api.devisisoft.com"
            val url = URL("${baseUrl.trimEnd('/')}/tasas")
            val conn = url.openConnection() as HttpURLConnection
            conn.requestMethod = "GET"
            conn.setRequestProperty("x-api-key", apiKey)
            conn.connectTimeout = 20000
            conn.readTimeout = 20000

            if (conn.responseCode == 200) {
                val text = conn.inputStream.bufferedReader().use { it.readText() }
                val json = JSONObject(text)
                val tasas = json.getJSONObject("tasas")
                val tendencias = json.optJSONObject("tendencias")

                val usd = tasas.optDouble("USD", 0.0)
                val eur = tasas.optDouble("ECU", tasas.optDouble("EUR", 0.0))
                val mlc = tasas.optDouble("MLC", 0.0)

                val fechaRaw = json.optString("fecha", "")
                val parsedTime = parseHoraMinuto(fechaRaw)
                val hora = parsedTime?.first ?: json.optInt("hora", 0)
                val minutos = parsedTime?.second ?: json.optInt("minutos", 0)

                prefs.edit().apply {
                    putString("usd", String.format(Locale.US, "%.2f", usd))
                    putString("eur", String.format(Locale.US, "%.2f", eur))
                    putString("mlc", String.format(Locale.US, "%.2f", mlc))
                    putString("trend_USD", encodeTrend(tendencias?.optJSONObject("USD")))
                    putString("trend_EUR", encodeTrend(tendencias?.optJSONObject("EUR") ?: tendencias?.optJSONObject("ECU")))
                    putString("trend_MLC", encodeTrend(tendencias?.optJSONObject("MLC")))
                    putString("fecha", fechaRaw)
                    putInt("hora", hora)
                    putInt("minutos", minutos)
                    putLong("last_widget_refresh", System.currentTimeMillis())
                    remove("last_fetch_error")
                    apply()
                }

                val updatedUsd = prefs.getString("usd", "...") ?: "..."
                val updatedEur = prefs.getString("eur", "...") ?: "..."
                val updatedMlc = prefs.getString("mlc", "...") ?: "..."
                val isDark = prefs.getBoolean("is_dark", false)
                appWidgetIds.forEach { id ->
                    buildWidgetView(context, appWidgetManager, id, updatedUsd, updatedEur, updatedMlc, isDark)
                }
            } else {
                prefs.edit().putLong("last_fetch_error", System.currentTimeMillis()).apply()
                repintarConError(context, appWidgetManager, appWidgetIds, prefs)
            }
            conn.disconnect()
        } catch (e: Exception) {
            e.printStackTrace()
            prefs.edit().putLong("last_fetch_error", System.currentTimeMillis()).apply()
            repintarConError(context, appWidgetManager, appWidgetIds, prefs)
        }
    }

    private fun repintarConError(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        prefs: SharedPreferences
    ) {
        val isDark = prefs.getBoolean("is_dark", false)
        val lastUsd = prefs.getString("usd", "...") ?: "..."
        val lastEur = prefs.getString("eur", "...") ?: "..."
        val lastMlc = prefs.getString("mlc", "...") ?: "..."
        appWidgetIds.forEach { id ->
            buildWidgetView(context, appWidgetManager, id, lastUsd, lastEur, lastMlc, isDark, isError = true)
        }
    }

    private fun hasRecentError(prefs: SharedPreferences): Boolean {
        val lastError = prefs.getLong("last_fetch_error", 0L)
        if (lastError == 0L) return false
        return System.currentTimeMillis() - lastError < 10000
    }

    private fun parseHoraMinuto(fecha: String): Pair<Int, Int>? {
        val timePart = fecha.substringAfter("T", "")
        if (timePart.length < 5) return null
        val hora = timePart.substring(0, 2).toIntOrNull() ?: return null
        val minutos = timePart.substring(3, 5).toIntOrNull() ?: return null
        return hora to minutos
    }

    private fun encodeTrend(obj: JSONObject?): String {
        if (obj == null) return ""
        val direction = obj.optString("direccion", "")
        val difference = obj.optDouble("diferencia", Double.NaN)
        if (direction.isBlank() || difference.isNaN()) return ""
        return "$direction|${String.format(Locale.US, "%.2f", difference)}"
    }
}
