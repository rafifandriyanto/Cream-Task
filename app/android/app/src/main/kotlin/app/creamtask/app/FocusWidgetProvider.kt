package app.creamtask.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * Read-only focus totals. Flutter writes a small JSON snapshot to
 * SharedPreferences; this provider only renders it, so the widget never
 * touches Drift while the engine is stopped.
 */
class FocusWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            appWidgetManager.updateAppWidget(appWidgetId, buildViews(context))
        }
    }

    companion object {
        private const val REQUEST_OPEN = 20
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val PREFS_KEY = "flutter.creamtask.widget_focus"

        /** Called by the Flutter method channel after a focus session. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, FocusWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val views = RemoteViews(
                context.packageName,
                R.layout.creamtask_focus_widget,
            )

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            views.setOnClickPendingIntent(
                R.id.focus_root,
                PendingIntent.getActivity(
                    context,
                    REQUEST_OPEN,
                    openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )

            val stats = readStats(context)
            val hasFocus = stats != null && (stats.first > 0 || stats.second > 0)
            views.setViewVisibility(
                R.id.focus_empty,
                if (hasFocus) View.GONE else View.VISIBLE,
            )
            views.setViewVisibility(
                R.id.focus_stats,
                if (hasFocus) View.VISIBLE else View.GONE,
            )
            if (stats != null) {
                views.setTextViewText(
                    R.id.focus_today_value,
                    context.getString(R.string.focus_widget_minutes, stats.first),
                )
                views.setTextViewText(
                    R.id.focus_week_value,
                    context.getString(R.string.focus_widget_minutes, stats.second),
                )
            }
            return views
        }

        private fun readStats(context: Context): Pair<Int, Int>? {
            val prefs = context.getSharedPreferences(
                PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(PREFS_KEY, null) ?: return null
            return try {
                val json = JSONObject(raw)
                Pair(
                    json.optInt("todayMinutes", 0),
                    json.optInt("weekMinutes", 0),
                )
            } catch (_: Exception) {
                null
            }
        }
    }
}
