package com.example.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/** Colores de un widget según el tema elegido en la app. */
class Tema private constructor(
    private val modo: String,
    val oscuro: Boolean,
    private val context: Context,
) {
    companion object {
        fun de(context: Context): Tema {
            val modo = WidgetData.prefs(context).getString("theme_mode", null) ?: "system"
            val noche = context.resources.configuration.uiMode and
                Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
            val oscuro = modo == "dark" || (modo == "system" && noche)
            return Tema(modo, oscuro, context)
        }
    }

    /** Desde Android 12 el widget puede seguir al sistema sin redibujarse. */
    private val automatico = modo == "system" && Build.VERSION.SDK_INT >= 31

    fun fondo(views: RemoteViews, id: Int) {
        val recurso = when {
            automatico -> R.drawable.widget_bg
            oscuro -> R.drawable.widget_bg_dark
            else -> R.drawable.widget_bg_light
        }
        views.setInt(id, "setBackgroundResource", recurso)
    }

    fun marca(views: RemoteViews, id: Int) {
        val recurso = when {
            automatico -> R.drawable.ic_brand_mark
            oscuro -> R.drawable.ic_brand_mark_dark
            else -> R.drawable.ic_brand_mark_light
        }
        views.setImageViewResource(id, recurso)
    }

    fun texto(views: RemoteViews, id: Int, color: Color) {
        if (automatico && Build.VERSION.SDK_INT >= 31) {
            views.setColorInt(id, "setTextColor", color.claro, color.oscuro)
        } else {
            views.setTextColor(id, if (oscuro) color.oscuro else color.claro)
        }
    }

    enum class Color(val claro: Int, val oscuro: Int) {
        TEXTO(0xFF0E1430.toInt(), 0xFFF1F3FC.toInt()),
        SECUNDARIO(0xFF575D76.toInt(), 0xFFA0A9C9.toInt()),
        ACENTO(0xFF2340C4.toInt(), 0xFF97A9FF.toInt()),
        SUBE(0xFF0A7250.toInt(), 0xFF45D6A2.toInt()),
        BAJA(0xFFBD332C.toInt(), 0xFFFF8078.toInt()),
    }
}

/** Comportamiento común: pintar, abrir la app y actualizarse. */
abstract class BaseTasasWidget : AppWidgetProvider() {
    protected abstract val accionRefrescar: String

    /** Construye la vista con lo guardado. */
    protected abstract fun construir(
        context: Context,
        opciones: Bundle,
        tema: Tema,
        cargando: Boolean,
    ): RemoteViews

    fun pintar(context: Context, cargando: Boolean = false) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(ComponentName(context, javaClass))
        val tema = Tema.de(context)
        ids.forEach { id ->
            manager.updateAppWidget(
                id,
                construir(context, manager.getAppWidgetOptions(id), tema, cargando),
            )
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == accionRefrescar) {
            descargarYPintar(context)
        } else {
            super.onReceive(context, intent)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        pintar(context)
        // El aviso periódico del sistema (cada 30 min) es cuando el widget se
        // pone al día solo, sin que haga falta abrir la app.
        if (WidgetData.configurado(context) && WidgetData.vencido(context)) {
            descargarYPintar(context)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        opciones: Bundle,
    ) {
        manager.updateAppWidget(id, construir(context, opciones, Tema.de(context), false))
    }

    private fun descargarYPintar(context: Context) {
        val app = context.applicationContext
        pintar(app, cargando = true)
        val pendiente = goAsync()
        Thread {
            try {
                WidgetData.descargar(app)
                Widgets.pintarTodos(app)
            } finally {
                pendiente.finish()
            }
        }.start()
    }

    /** Botón de actualizar, reloj de carga y toque para abrir la app. */
    protected fun conectar(
        context: Context,
        views: RemoteViews,
        tema: Tema,
        cargando: Boolean,
    ) {
        val inmutable = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val abrir = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            PendingIntent.getActivity(context, 0, abrir, inmutable),
        )
        val refrescar = Intent(context, javaClass).setAction(accionRefrescar)
        views.setOnClickPendingIntent(
            R.id.widget_refresh_container,
            PendingIntent.getBroadcast(context, 1, refrescar, inmutable),
        )

        val fallo = WidgetData.conError(context)
        views.setTextViewText(R.id.widget_refresh, if (fallo) "!" else "↻")
        tema.texto(views, R.id.widget_refresh, if (fallo) Tema.Color.BAJA else Tema.Color.ACENTO)
        views.setViewVisibility(R.id.widget_refresh, if (cargando) View.GONE else View.VISIBLE)
        views.setViewVisibility(
            R.id.widget_refresh_progress,
            if (cargando) View.VISIBLE else View.GONE,
        )
    }

    protected fun colorCambio(signo: Int): Tema.Color = when {
        signo > 0 -> Tema.Color.SUBE
        signo < 0 -> Tema.Color.BAJA
        else -> Tema.Color.SECUNDARIO
    }

    protected fun mensajeVacio(context: Context): String = context.getString(
        if (WidgetData.configurado(context)) R.string.widget_sin_datos
        else R.string.widget_sin_configurar,
    )
}

object Widgets {
    fun pintarTodos(context: Context) {
        TasasWidgetProvider().pintar(context)
        TasasSummaryWidgetProvider().pintar(context)
    }
}
