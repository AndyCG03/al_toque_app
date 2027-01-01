package com.example.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/** Franja de una fila. Muestra de una a cuatro monedas según el ancho. */
class TasasSummaryWidgetProvider : BaseTasasWidget() {
    override val accionRefrescar = "com.example.app.REFRESH_SUMMARY_WIDGET"

    override fun construir(
        context: Context,
        opciones: Bundle,
        tema: Tema,
        cargando: Boolean,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_summary_layout)
        tema.fondo(views, R.id.widget_root)
        tema.texto(views, R.id.widget_empty, Tema.Color.SECUNDARIO)
        conectar(context, views, tema, cargando)

        val datos = WidgetData.snapshot(context)
        views.removeAllViews(R.id.widget_columns)
        views.setViewVisibility(R.id.widget_empty, if (datos == null) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.widget_empty, mensajeVacio(context))

        val ancho = opciones.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
        val columnas = when {
            ancho < 140 -> 1
            ancho < 210 -> 2
            ancho < 300 -> 3
            else -> 4
        }

        datos?.filas?.take(columnas)?.forEach { fila ->
            val vista = RemoteViews(context.packageName, R.layout.widget_column)
            vista.setTextViewText(R.id.column_label, fila.etiqueta)
            vista.setTextViewText(R.id.column_value, fila.valor)
            vista.setTextViewText(R.id.column_change, fila.cambio)
            tema.texto(vista, R.id.column_label, Tema.Color.ACENTO)
            tema.texto(vista, R.id.column_value, Tema.Color.TEXTO)
            tema.texto(vista, R.id.column_change, colorCambio(fila.signo))
            views.addView(R.id.widget_columns, vista)
        }
        return views
    }
}
