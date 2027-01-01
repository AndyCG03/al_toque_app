package com.example.app

import android.graphics.Color

data class WidgetThemePalette(
    val background: Int,
    val text: Int,
    val secondaryText: Int,
    val accent: Int,
    val positive: Int,
    val negative: Int
)

fun widgetThemePalette(isDark: Boolean): WidgetThemePalette {
    return if (isDark) {
        WidgetThemePalette(
            background = Color.parseColor("#1E1E21"),
            text = Color.parseColor("#F2F2F7"),
            secondaryText = Color.parseColor("#8E8E93"),
            accent = Color.parseColor("#0A84FF"),
            positive = Color.parseColor("#34C759"),
            negative = Color.parseColor("#FF3B30")
        )
    } else {
        WidgetThemePalette(
            background = Color.parseColor("#FFFFFF"),
            text = Color.parseColor("#1D1D1F"),
            secondaryText = Color.parseColor("#6E6E73"),
            accent = Color.parseColor("#0071EB"),
            positive = Color.parseColor("#34C759"),
            negative = Color.parseColor("#FF3B30")
        )
    }
}
