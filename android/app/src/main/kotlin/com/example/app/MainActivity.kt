package com.example.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.example.app/widget")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "nativeFetch" -> nativeFetch(
                        call.argument<String>("url") ?: "",
                        call.argument<String>("apiKey") ?: "",
                        result,
                    )
                    "syncWidget" -> {
                        guardar(call)
                        Widgets.pintarTodos(applicationContext)
                        result.success(true)
                    }
                    "getWidgetSnapshot" -> {
                        val prefs = WidgetData.prefs(this)
                        result.success(
                            mapOf(
                                "json" to prefs.getString("snapshot_json", null),
                                "at" to prefs.getLong("snapshot_at", 0L),
                            ),
                        )
                    }
                    "canPinWidget" -> result.success(puedeFijar())
                    "pinWidget" -> result.success(fijar(call.argument<Boolean>("compacto") == true))
                    else -> result.notImplemented()
                }
            }
    }

    private fun guardar(call: MethodCall) {
        val prefs = WidgetData.prefs(this)
        val editor = prefs.edit()

        // Solo se sustituyen las tasas si las de la app son más recientes que
        // las que el widget haya descargado por su cuenta.
        val json = call.argument<String>("snapshot")
        val at = call.argument<Number>("snapshot_at")?.toLong() ?: 0L
        if (json != null && at >= prefs.getLong("snapshot_at", 0L)) {
            editor.putString("snapshot_json", json)
            editor.putLong("snapshot_at", at)
            editor.putBoolean("last_fetch_error", false)
        }

        editor.putString("widget_currencies", call.argument<String>("favoritas"))
        editor.putString("theme_mode", call.argument<String>("tema"))
        call.argument<String>("api_key")?.takeIf { it.isNotBlank() }
            ?.let { editor.putString("api_key", it) }
        call.argument<String>("base_url")?.takeIf { it.isNotBlank() }
            ?.let { editor.putString("base_url", it.trim()) }
        editor.commit()
    }

    private fun puedeFijar(): Boolean =
        Build.VERSION.SDK_INT >= 26 &&
            AppWidgetManager.getInstance(this).isRequestPinAppWidgetSupported

    private fun fijar(compacto: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < 26 || !puedeFijar()) return false
        val clase =
            if (compacto) TasasSummaryWidgetProvider::class.java else TasasWidgetProvider::class.java
        return AppWidgetManager.getInstance(this)
            .requestPinAppWidget(ComponentName(this, clase), null, null)
    }

    private fun nativeFetch(url: String, apiKey: String, result: MethodChannel.Result) {
        val principal = Handler(Looper.getMainLooper())
        Thread {
            val respuesta: Map<String, Any> = try {
                val conexion = URL(url).openConnection() as HttpURLConnection
                conexion.setRequestProperty("x-api-key", apiKey)
                conexion.connectTimeout = 25000
                conexion.readTimeout = 25000

                val codigo = conexion.responseCode
                val flujo = if (codigo in 200..299) conexion.inputStream else conexion.errorStream
                val cuerpo = flujo?.bufferedReader()?.use { it.readText() } ?: ""
                conexion.disconnect()
                mapOf("statusCode" to codigo, "body" to cuerpo)
            } catch (e: Exception) {
                mapOf("statusCode" to 0, "error" to (e.message ?: "Error desconocido"))
            }
            principal.post { result.success(respuesta) }
        }.start()
    }
}
