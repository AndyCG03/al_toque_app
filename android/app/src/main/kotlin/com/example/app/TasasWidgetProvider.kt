package com.example.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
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
        newOptions: android.os.Bundle
    ) {
        updateWidgetView(context, appWidgetManager, appWidgetId)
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

        val palette = widgetThemePalette(isDark)

        views.setInt(R.id.widget_root, "setBackgroundColor", palette.background)
        views.setTextColor(R.id.widget_header, palette.accent)
        views.setTextColor(R.id.label_usd, palette.accent)
        views.setTextColor(R.id.label_eur, palette.accent)
        views.setTextColor(R.id.label_mlc, palette.accent)
        views.setTextColor(R.id.tv_usd, palette.text)
        views.setTextColor(R.id.tv_eur, palette.text)
        views.setTextColor(R.id.tv_mlc, palette.text)
        views.setTextColor(R.id.widget_refresh, if (isError) palette.negative else palette.accent)
        views.setTextColor(R.id.widget_time, palette.secondaryText)

        views.setTextViewText(R.id.tv_usd, usdText)
        views.setTextViewText(R.id.tv_eur, eurText)
        views.setTextViewText(R.id.tv_mlc, mlcText)
        views.setTextViewText(R.id.widget_refresh, if (isError) "!" else "\u21bb")

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        views.setTextViewText(R.id.tv_trend_usd, trendText(prefs, "USD"))
        views.setTextViewText(R.id.tv_trend_eur, trendText(prefs, "EUR"))
        views.setTextViewText(R.id.tv_trend_mlc, trendText(prefs, "MLC"))
        views.setTextColor(R.id.tv_trend_usd, trendColor(prefs, "USD", palette))
        views.setTextColor(R.id.tv_trend_eur, trendColor(prefs, "EUR", palette))
        views.setTextColor(R.id.tv_trend_mlc, trendColor(prefs, "MLC", palette))

        val hora = prefs.getInt("hora", -1)
        val minutos = prefs.getInt("minutos", -1)
        if (hora >= 0 && minutos >= 0) {
            views.setTextViewText(
                R.id.widget_time,
                "Actualizado: ${hora.toString().padStart(2, '0')}:${minutos.toString().padStart(2, '0')}"
            )
        } else {
            views.setTextViewText(R.id.widget_time, "")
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

        views.setViewVisibility(R.id.widget_refresh, if (isRefreshing) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.widget_refresh_progress, if (isRefreshing) View.VISIBLE else View.GONE)

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun trendText(prefs: SharedPreferences, currency: String): String {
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

    private fun trendColor(prefs: SharedPreferences, currency: String, palette: WidgetThemePalette): Int {
        val raw = prefs.getString("trend_$currency", null).orEmpty()
        val direction = raw.substringBefore("|", "")
        return when (direction) {
            "subida" -> palette.positive
            "bajada" -> palette.negative
            else -> palette.secondaryText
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
