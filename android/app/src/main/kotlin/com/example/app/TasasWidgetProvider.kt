package com.example.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/** Lista de tasas. Muestra más filas cuanto más alto sea. */
class TasasWidgetProvider : BaseTasasWidget() {
    override val accionRefrescar = "com.example.app.REFRESH_WIDGET"

    override fun construir(
        context: Context,
        opciones: Bundle,
        tema: Tema,
        cargando: Boolean,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_layout)
        tema.fondo(views, R.id.widget_root)
        tema.marca(views, R.id.widget_logo)
        tema.texto(views, R.id.widget_header, Tema.Color.TEXTO)
        tema.texto(views, R.id.widget_time, Tema.Color.SECUNDARIO)
        tema.texto(views, R.id.widget_empty, Tema.Color.SECUNDARIO)
        conectar(context, views, tema, cargando)

        val datos = WidgetData.snapshot(context)
        views.removeAllViews(R.id.widget_rows)
        views.setViewVisibility(R.id.widget_empty, if (datos == null) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_empty, mensajeVacio(context))
        views.setTextViewText(R.id.widget_time, datos?.actualizado ?: "")

        // En vertical, la altura real del widget es la máxima que informa Android.
        val alto = opciones.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
        val filas = ((alto - 50) / 26).coerceIn(2, 8)

        datos?.filas?.take(filas)?.forEach { fila ->
            val vista = RemoteViews(context.packageName, R.layout.widget_row)
            vista.setTextViewText(R.id.row_label, fila.etiqueta)
            vista.setTextViewText(R.id.row_value, fila.valor)
            vista.setTextViewText(R.id.row_change, fila.cambio)
            tema.texto(vista, R.id.row_label, Tema.Color.ACENTO)
            tema.texto(vista, R.id.row_value, Tema.Color.TEXTO)
            tema.texto(vista, R.id.row_change, colorCambio(fila.signo))
            views.addView(R.id.widget_rows, vista)
        }
        return views
    }
}
