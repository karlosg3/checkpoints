package com.karlosg3.checkpoints

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

object CheckpointsWidgetManager {
    private const val PREFS_NAME = "checkpoints_widgets_prefs"

    const val SLOT_YEAR = "year"
    const val SLOT_MONTH = "month"
    const val SLOT_PINNED = "pinned"

    fun syncWidgets(context: Context, payload: Map<*, *>) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val editor = prefs.edit()
        for (slot in listOf(SLOT_YEAR, SLOT_MONTH, SLOT_PINNED)) {
            val map = payload[slot] as? Map<*, *> ?: continue
            val json = JSONObject()
            for ((k, v) in map) {
                if (k != null && v != null) {
                    json.put(k.toString(), v)
                }
            }
            editor.putString(slot, json.toString())
        }
        editor.apply()

        refreshAllWidgets(context)
    }

    fun refreshAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        refreshProvider(context, manager, YearGoalWidgetProvider::class.java, SLOT_YEAR)
        refreshProvider(context, manager, MonthGoalWidgetProvider::class.java, SLOT_MONTH)
        refreshProvider(context, manager, PinnedGoalWidgetProvider::class.java, SLOT_PINNED)
    }

    private fun refreshProvider(
        context: Context,
        manager: AppWidgetManager,
        providerClass: Class<out AppWidgetProvider>,
        slot: String,
    ) {
        val ids = manager.getAppWidgetIds(ComponentName(context, providerClass))
        if (ids.isEmpty()) return
        for (widgetId in ids) {
            updateSingleWidget(context, manager, widgetId, slot)
        }
    }

    fun updateSingleWidget(
        context: Context,
        manager: AppWidgetManager,
        appWidgetId: Int,
        slot: String,
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(slot, null)
        val data = if (raw != null) {
            try {
                JSONObject(raw)
            } catch (_: Exception) {
                JSONObject()
            }
        } else {
            JSONObject()
        }

        val defaultEyebrow = when (slot) {
            SLOT_YEAR -> "META DEL AÑO 2027"
            SLOT_MONTH -> "META DEL MES"
            else -> "META FIJADA"
        }
        val defaultTitle = when (slot) {
            SLOT_YEAR -> "Define tu Meta del Año"
            SLOT_MONTH -> "Define tu Meta del Mes"
            else -> "Usa Pinnear meta en Checkpoints"
        }

        val eyebrow = data.optString("eyebrow", defaultEyebrow).ifEmpty { defaultEyebrow }
        val title = data.optString("title", defaultTitle).ifEmpty { defaultTitle }
        val categoryLabel = data.optString("categoryLabel", "Checkpoints").ifEmpty { "Checkpoints" }
        val metricLabel = data.optString("metricLabel", "Toca para abrir Checkpoints")
        val footerNote = data.optString("footerNote", "")
        val percent = data.optInt("percent", 0).coerceIn(0, 100)
        val hasGoal = data.optBoolean("hasGoal", false)
        val isCompleted = data.optBoolean("isCompleted", false)
        val isProgressBased = data.optBoolean("isProgressBased", false)

        val views = RemoteViews(context.packageName, R.layout.widget_checkpoint_card)
        views.setTextViewText(R.id.widget_eyebrow, eyebrow)
        views.setTextViewText(R.id.widget_category, categoryLabel)
        views.setTextViewText(R.id.widget_title, title)
        views.setTextViewText(R.id.widget_metric, metricLabel)

        val badgeText = when {
            !hasGoal -> "2027"
            isCompleted -> "✓"
            isProgressBased -> "$percent%"
            else -> "Activa"
        }
        views.setTextViewText(R.id.widget_badge, badgeText)

        if (hasGoal && isProgressBased) {
            views.setViewVisibility(R.id.widget_progress, View.VISIBLE)
            views.setProgressBar(R.id.widget_progress, 100, percent, false)
        } else {
            views.setViewVisibility(R.id.widget_progress, View.GONE)
        }

        if (footerNote.isNotEmpty()) {
            views.setViewVisibility(R.id.widget_footer, View.VISIBLE)
            views.setTextViewText(R.id.widget_footer, footerNote)
        } else {
            views.setViewVisibility(R.id.widget_footer, View.GONE)
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("widget_slot", slot)
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0
        val pendingIntent = PendingIntent.getActivity(
            context,
            slot.hashCode(),
            launchIntent,
            pendingFlags,
        )
        views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)

        manager.updateAppWidget(appWidgetId, views)
    }

    fun requestPinWidget(context: Context, kind: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return false
        }
        val manager = AppWidgetManager.getInstance(context)
        if (!manager.isRequestPinAppWidgetSupported) {
            return false
        }
        val providerClass = when (kind) {
            SLOT_YEAR -> YearGoalWidgetProvider::class.java
            SLOT_MONTH -> MonthGoalWidgetProvider::class.java
            else -> PinnedGoalWidgetProvider::class.java
        }
        val provider = ComponentName(context, providerClass)
        return manager.requestPinAppWidget(provider, null, null)
    }
}

class YearGoalWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            CheckpointsWidgetManager.updateSingleWidget(
                context,
                appWidgetManager,
                widgetId,
                CheckpointsWidgetManager.SLOT_YEAR,
            )
        }
    }
}

class MonthGoalWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            CheckpointsWidgetManager.updateSingleWidget(
                context,
                appWidgetManager,
                widgetId,
                CheckpointsWidgetManager.SLOT_MONTH,
            )
        }
    }
}

class PinnedGoalWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (widgetId in appWidgetIds) {
            CheckpointsWidgetManager.updateSingleWidget(
                context,
                appWidgetManager,
                widgetId,
                CheckpointsWidgetManager.SLOT_PINNED,
            )
        }
    }
}
