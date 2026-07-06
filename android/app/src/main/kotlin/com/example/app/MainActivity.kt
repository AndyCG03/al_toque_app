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
                    val data = mapOf(
                        "usd" to (prefs.getString("usd", "...") ?: "..."),
                        "eur" to (prefs.getString("eur", "...") ?: "..."),
                        "mlc" to (prefs.getString("mlc", "...") ?: "..."),
                        "timestamp" to prefs.getLong("last_widget_refresh", 0L)
                    )
                    result.success(data)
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
        // Si la activity se creó desde el widget (primer lanzamiento),
        // el intent ya se manejó en configureFlutterEngine.
    }

    private fun handleRefreshIntent(intent: Intent?) {
        if (intent?.action == "com.example.app.REFRESH_WIDGET") {
            widgetChannel.invokeMethod("refresh", null)
        }
    }

    private fun saveWidgetData(call: MethodCall) {
        val prefs = getSharedPreferences("widget_data", Context.MODE_PRIVATE)
        prefs.edit().apply {
            putString("usd", call.argument<String>("usd") ?: "...")
            putString("eur", call.argument<String>("eur") ?: "...")
            putString("mlc", call.argument<String>("mlc") ?: "...")
            putBoolean("is_dark", call.argument<Boolean>("is_dark") ?: false)
            val apiKey = call.argument<String>("api_key")
            if (apiKey != null) putString("api_key", apiKey)
            apply()
        }
    }

    private fun triggerWidgetUpdate() {
        val manager = AppWidgetManager.getInstance(this)
        val component = ComponentName(this, TasasWidgetProvider::class.java)
        val ids = manager.getAppWidgetIds(component)
        val intent = Intent(this, TasasWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        }
        sendBroadcast(intent)
    }
}
