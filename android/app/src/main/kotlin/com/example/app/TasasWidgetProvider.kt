package com.example.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

class TasasWidgetProvider : AppWidgetProvider() {

    companion object {
        const val REFRESH_ACTION = "com.example.app.REFRESH_WIDGET"
        const val PREFS_NAME = "widget_data"
        const val KEY_WIDTH_PREFIX = "widget_width_"
        // Mostrar refresh solo cuando el widget mida >= 300dp (~4 celdas)
        const val MIN_WIDTH_FOR_REFRESH = 300f
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == REFRESH_ACTION) {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, TasasWidgetProvider::class.java)
            val ids = appWidgetManager.getAppWidgetIds(component)
            // Mostrar estado de carga inmediatamente
            showLoadingState(context, appWidgetManager, ids)
            Thread {
                fetchAndUpdateRates(context, appWidgetManager, ids)
            }.start()
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { id ->
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.contains("${KEY_WIDTH_PREFIX}$id")) {
                val info = appWidgetManager.getAppWidgetInfo(id)
                if (info != null) {
                    prefs.edit().putFloat("${KEY_WIDTH_PREFIX}$id", info.minWidth.toFloat()).apply()
                }
            }
            updateWidgetView(context, appWidgetManager, id)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle
    ) {
        val minWidth = newOptions.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE).edit()
            .putFloat("${KEY_WIDTH_PREFIX}$appWidgetId", minWidth.toFloat())
            .apply()
        updateWidgetView(context, appWidgetManager, appWidgetId)
    }

    private fun getWidgetWidthDp(context: Context, appWidgetId: Int): Float {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val stored = prefs.getFloat("${KEY_WIDTH_PREFIX}$appWidgetId", -1f)
        return if (stored >= 0f) stored else 180f
    }

    private fun showLoadingState(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val isDark = prefs.getBoolean("is_dark", false)

        appWidgetIds.forEach { id ->
            buildWidgetView(context, appWidgetManager, id, "---", "---", "---", isDark)
        }
    }

    private fun buildWidgetView(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        usdText: String,
        eurText: String,
        mlcText: String,
        isDark: Boolean
    ) {
        val views = RemoteViews(context.packageName, R.layout.widget_layout)

        val bgColor = if (isDark) Color.parseColor("#1E1E1E") else Color.WHITE
        val textColor = if (isDark) Color.WHITE else Color.parseColor("#212121")
        val accentColor = if (isDark) Color.parseColor("#64B5F6") else Color.parseColor("#1565C0")

        views.setInt(R.id.widget_root, "setBackgroundColor", bgColor)
        views.setTextColor(R.id.tv_usd, textColor)
        views.setTextColor(R.id.tv_eur, textColor)
        views.setTextColor(R.id.tv_mlc, textColor)
        views.setTextColor(R.id.label_usd, accentColor)
        views.setTextColor(R.id.label_eur, accentColor)
        views.setTextColor(R.id.label_mlc, accentColor)
        views.setTextColor(R.id.btn_refresh, accentColor)

        views.setTextViewText(R.id.tv_usd, usdText)
        views.setTextViewText(R.id.tv_eur, eurText)
        views.setTextViewText(R.id.tv_mlc, mlcText)

        // Abrir app al tocar el fondo del widget
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPi = PendingIntent.getActivity(
            context, 0, openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.widget_root, openPi)

        // Botón refresh: broadcast al propio provider (NO abre la app)
        val refreshIntent = Intent(context, TasasWidgetProvider::class.java).apply {
            action = REFRESH_ACTION
        }
        val refreshPi = PendingIntent.getBroadcast(
            context, 1, refreshIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        views.setOnClickPendingIntent(R.id.btn_refresh, refreshPi)

        // Mostrar u ocultar refresh según el ancho del widget
        val widthDp = getWidgetWidthDp(context, appWidgetId)
        views.setViewVisibility(
            R.id.refresh_container,
            if (widthDp >= MIN_WIDTH_FOR_REFRESH) View.VISIBLE else View.GONE
        )

        appWidgetManager.updateAppWidget(appWidgetId, views)
    }

    private fun updateWidgetView(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val usd = prefs.getString("usd", "...") ?: "..."
        val eur = prefs.getString("eur", "...") ?: "..."
        val mlc = prefs.getString("mlc", "...") ?: "..."
        val isDark = prefs.getBoolean("is_dark", false)

        buildWidgetView(context, appWidgetManager, appWidgetId, usd, eur, mlc, isDark)
    }

    private fun fetchAndUpdateRates(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val apiKey = prefs.getString("api_key", "") ?: ""
            if (apiKey.isEmpty()) return

            val url = URL("https://altoque-api.devisisoft.com/tasas")
            val conn = url.openConnection() as HttpURLConnection
            conn.requestMethod = "GET"
            conn.setRequestProperty("x-api-key", apiKey)
            conn.connectTimeout = 20000
            conn.readTimeout = 20000

            val responseCode = conn.responseCode
            if (responseCode == 200) {
                val text = conn.inputStream.bufferedReader().use { it.readText() }
                val json = JSONObject(text)
                val tasas = json.getJSONObject("tasas")

                val usd = tasas.optDouble("USD", 0.0)
                val eur = tasas.optDouble("ECU", tasas.optDouble("EUR", 0.0))
                val mlc = tasas.optDouble("MLC", 0.0)

                val usdStr = String.format("%.2f", usd)
                val eurStr = String.format("%.2f", eur)
                val mlcStr = String.format("%.2f", mlc)

                prefs.edit().apply {
                    putString("usd", usdStr)
                    putString("eur", eurStr)
                    putString("mlc", mlcStr)
                    putLong("last_widget_refresh", System.currentTimeMillis())
                    apply()
                }

                // Actualizar todas las instancias del widget
                val isDark = prefs.getBoolean("is_dark", false)
                appWidgetIds.forEach { id ->
                    buildWidgetView(context, appWidgetManager, id, usdStr, eurStr, mlcStr, isDark)
                }
            }
            conn.disconnect()
        } catch (e: Exception) {
            e.printStackTrace()
            // Restaurar último valor conocido en vez de mostrar "---"
            val isDark = prefs.getBoolean("is_dark", false)
            val lastUsd = prefs.getString("usd", null)
            if (lastUsd != null) {
                val lastEur = prefs.getString("eur", "...") ?: "..."
                val lastMlc = prefs.getString("mlc", "...") ?: "..."
                appWidgetIds.forEach { id ->
                    buildWidgetView(context, appWidgetManager, id, lastUsd, lastEur, lastMlc, isDark)
                }
            }
        }
    }
}
