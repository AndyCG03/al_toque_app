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

class TasasSummaryWidgetProvider : AppWidgetProvider() {

    companion object {
        const val REFRESH_ACTION = "com.example.app.REFRESH_SUMMARY_WIDGET"
        const val PREFS_NAME = "widget_data"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == REFRESH_ACTION) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, TasasSummaryWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            // Mismo mecanismo que el widget grande: ProgressBar nativo en
            // vez de animar manualmente el ícono con setRotation.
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
        val views = RemoteViews(context.packageName, R.layout.widget_summary_layout)

        val bgColor = if (isDark) Color.parseColor("#1E1E1E") else Color.WHITE
        val textColor = if (isDark) Color.WHITE else Color.parseColor("#212121")
        val accentColor = TasasWidgetProvider.getWidgetAccentColor(context, isDark)
        val errorColor = Color.parseColor("#C62828")
        val chipBg = if (isDark) Color.parseColor("#223A5A") else Color.parseColor("#1A1565C0")

        views.setInt(R.id.widget_root, "setBackgroundColor", bgColor)
        views.setInt(R.id.widget_refresh_container, "setBackgroundColor", chipBg)
        views.setTextColor(R.id.widget_refresh, if (isError) errorColor else accentColor)
        views.setTextColor(R.id.label_usd, accentColor)
        views.setTextColor(R.id.label_eur, accentColor)
        views.setTextColor(R.id.label_mlc, accentColor)
        views.setTextColor(R.id.tv_usd, textColor)
        views.setTextColor(R.id.tv_eur, textColor)
        views.setTextColor(R.id.tv_mlc, textColor)

        views.setTextViewText(R.id.label_usd, "USD")
        views.setTextViewText(R.id.label_eur, "EUR")
        views.setTextViewText(R.id.label_mlc, "MLC")
        views.setTextViewText(R.id.tv_usd, usdText)
        views.setTextViewText(R.id.tv_eur, eurText)
        views.setTextViewText(R.id.tv_mlc, mlcText)
        views.setTextViewText(R.id.widget_refresh, if (isError) "!" else "\u21bb")

        // Refresh: mismo mecanismo que el widget grande (ProgressBar nativo).
        views.setViewVisibility(R.id.widget_refresh, if (isRefreshing) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.widget_refresh_progress, if (isRefreshing) View.VISIBLE else View.GONE)

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            context,
            20,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, openPi)

        val refreshIntent = Intent(context, TasasSummaryWidgetProvider::class.java).apply {
            action = REFRESH_ACTION
        }
        val refreshPi = PendingIntent.getBroadcast(
            context,
            21,
            refreshIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_refresh, refreshPi)
        views.setOnClickPendingIntent(R.id.widget_refresh_container, refreshPi)

        appWidgetManager.updateAppWidget(appWidgetId, views)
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
                prefs.edit().putLong("last_fetch_error", System.currentTimeMillis()).apply()
                repintarConError(context, appWidgetManager, appWidgetIds, prefs)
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

                val usd = tasas.optDouble("USD", 0.0)
                val eur = tasas.optDouble("ECU", tasas.optDouble("EUR", 0.0))
                val mlc = tasas.optDouble("MLC", 0.0)

                prefs.edit().apply {
                    putString("usd", String.format(Locale.US, "%.2f", usd))
                    putString("eur", String.format(Locale.US, "%.2f", eur))
                    putString("mlc", String.format(Locale.US, "%.2f", mlc))
                    putString("fecha", json.optString("fecha", ""))
                    putInt("hora", json.optInt("hora", 0))
                    putInt("minutos", json.optInt("minutos", 0))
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
}
