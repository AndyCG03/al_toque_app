package com.example.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private lateinit var widgetChannel: MethodChannel

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.example.app/widget"
        )
        widgetChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidget" -> {
                    saveWidgetData(call)
                    triggerWidgetUpdate()
                    result.success(true)
                }
                        "getWidgetRates" -> {
                    val prefs = getSharedPreferences("widget_data", Context.MODE_PRIVATE)
                    val data = mutableMapOf<String, Any>(
                        "usd" to (prefs.getString("usd", "...") ?: "..."),
                        "eur" to (prefs.getString("eur", "...") ?: "..."),
                        "mlc" to (prefs.getString("mlc", "...") ?: "..."),
                        "trend_USD" to (prefs.getString("trend_USD", "") ?: ""),
                        "trend_EUR" to (prefs.getString("trend_EUR", "") ?: ""),
                        "trend_MLC" to (prefs.getString("trend_MLC", "") ?: ""),
                        "timestamp" to prefs.getLong("last_widget_refresh", 0L)
                    )
                    val fecha = prefs.getString("fecha", null)
                    if (fecha != null && fecha.isNotEmpty()) {
                        data["fecha"] = fecha
                        data["hora"] = prefs.getInt("hora", 0)
                        data["minutos"] = prefs.getInt("minutos", 0)
                    }
                    val baseUrl = prefs.getString("base_url", null)
                    if (!baseUrl.isNullOrEmpty()) {
                        data["base_url"] = baseUrl
                    }
                    result.success(data)
                }
                "nativeFetch" -> {
                    val url = call.argument<String>("url") ?: ""
                    val apiKey = call.argument<String>("apiKey") ?: ""
                    nativeFetch(url, apiKey, result)
                }
                "pushWidgetConfig" -> {
                    val prefs = getSharedPreferences("widget_data", Context.MODE_PRIVATE)
                    prefs.edit().apply {
                        val apiKey = call.argument<String>("api_key")
                        if (apiKey != null) putString("api_key", apiKey)
                        val baseUrl = call.argument<String>("base_url")
                        if (!baseUrl.isNullOrBlank()) putString("base_url", baseUrl.trim())
                        commit()
                    }
                    result.success(true)
                }
                "setWidgetColor" -> {
                    val color = call.argument<String>("color") ?: ""
                    getSharedPreferences("widget_data", Context.MODE_PRIVATE)
                        .edit().putString("widget_color", color).commit()
                    triggerWidgetUpdate()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        handleRefreshIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleRefreshIntent(intent)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    private fun handleRefreshIntent(intent: Intent?) {
        if (intent?.action == "com.example.app.REFRESH_WIDGET") {
            widgetChannel.invokeMethod("refresh", null)
        }
    }

    private fun nativeFetch(url: String, apiKey: String, result: MethodChannel.Result) {
        Thread {
            try {
                val conn = URL(url).openConnection() as HttpURLConnection
                conn.requestMethod = "GET"
                conn.setRequestProperty("x-api-key", apiKey)
                conn.connectTimeout = 30000
                conn.readTimeout = 30000

                val code = conn.responseCode
                val body = if (code in 200..299) {
                    conn.inputStream.bufferedReader().use { it.readText() }
                } else {
                    conn.errorStream?.bufferedReader()?.use { it.readText() } ?: ""
                }
                conn.disconnect()

                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    result.success(mapOf(
                        "statusCode" to code,
                        "body" to body,
                    ))
                }
            } catch (e: Exception) {
                android.os.Handler(android.os.Looper.getMainLooper()).post {
                    result.success(mapOf(
                        "statusCode" to 0,
                        "error" to (e.message ?: "Error desconocido"),
                    ))
                }
            }
        }.start()
    }

    private fun saveWidgetData(call: MethodCall) {
        val prefs = getSharedPreferences("widget_data", Context.MODE_PRIVATE)
        prefs.edit().apply {
            putString("usd", call.argument<String>("usd") ?: "...")
            putString("eur", call.argument<String>("eur") ?: "...")
            putString("mlc", call.argument<String>("mlc") ?: "...")
            putString("trend_USD", call.argument<String>("trend_USD") ?: "")
            putString("trend_EUR", call.argument<String>("trend_EUR") ?: "")
            putString("trend_MLC", call.argument<String>("trend_MLC") ?: "")
            putBoolean("is_dark", call.argument<Boolean>("is_dark") ?: false)
            val fecha = call.argument<String>("fecha")
            if (fecha != null) putString("fecha", fecha)
            val hora = call.argument<Int>("hora")
            if (hora != null) putInt("hora", hora)
            val minutos = call.argument<Int>("minutos")
            if (minutos != null) putInt("minutos", minutos)
            putLong("last_widget_refresh", System.currentTimeMillis())
            val apiKey = call.argument<String>("api_key")
            if (apiKey != null) putString("api_key", apiKey)
            val baseUrl = call.argument<String>("base_url")
            if (!baseUrl.isNullOrBlank()) putString("base_url", baseUrl.trim())
            commit()
        }
    }

    private fun triggerWidgetUpdate() {
        val manager = AppWidgetManager.getInstance(this)

        val mainComponent = ComponentName(this, TasasWidgetProvider::class.java)
        val mainIds = manager.getAppWidgetIds(mainComponent)
        val mainIntent = Intent(this, TasasWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, mainIds)
        }
        sendBroadcast(mainIntent)

        val summaryComponent = ComponentName(this, TasasSummaryWidgetProvider::class.java)
        val summaryIds = manager.getAppWidgetIds(summaryComponent)
        val summaryIntent = Intent(this, TasasSummaryWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, summaryIds)
        }
        sendBroadcast(summaryIntent)
    }
}
