package app.creamtask.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Read-only countdown to the nearest open task. Flutter writes the task
 * snapshot to SharedPreferences; this provider only renders it.
 */
class CountdownWidgetProvider : AppWidgetProvider() {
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
        private const val REQUEST_OPEN = 30
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val PREFS_KEY = "flutter.creamtask.widget_tasks"
        private const val WINDOW_DAYS = 30

        /** Called by the Flutter method channel after a task write. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, CountdownWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val views = RemoteViews(
                context.packageName,
                R.layout.creamtask_countdown_widget,
            )

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            views.setOnClickPendingIntent(
                R.id.countdown_root,
                PendingIntent.getActivity(
                    context,
                    REQUEST_OPEN,
                    openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )

            val deadline = nextDeadline(context)
            views.setViewVisibility(
                R.id.countdown_empty,
                if (deadline == null) View.VISIBLE else View.GONE,
            )
            views.setViewVisibility(
                R.id.countdown_content,
                if (deadline == null) View.GONE else View.VISIBLE,
            )
            if (deadline != null) {
                views.setTextViewText(
                    R.id.countdown_task_title,
                    deadline.title,
                )
                views.setTextViewText(
                    R.id.countdown_due,
                    SimpleDateFormat(
                        "d MMM, HH:mm",
                        Locale.getDefault(),
                    ).format(Date(deadline.dueMillis)),
                )
                views.setTextViewText(
                    R.id.countdown_value,
                    countdownText(context, deadline.dueMillis),
                )
            }
            return views
        }

        private data class Deadline(val title: String, val dueMillis: Long)

        private fun nextDeadline(context: Context): Deadline? {
            val prefs = context.getSharedPreferences(
                PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(PREFS_KEY, null) ?: return null
            val start = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val end = start + WINDOW_DAYS * 24L * 60L * 60L * 1000L
            var best: Deadline? = null
            try {
                val array = JSONArray(raw)
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    if (item.optBoolean("done", false)) continue
                    val due = item.optLong("due", 0L)
                    if (due < start || due >= end) continue
                    val title = item.optString("title", "").trim()
                    if (title.isEmpty()) continue
                    if (best == null || due < best.dueMillis) {
                        best = Deadline(title, due)
                    }
                }
            } catch (_: Exception) {
                return null
            }
            return best
        }

        private fun countdownText(context: Context, dueMillis: Long): String {
            val remaining = dueMillis - System.currentTimeMillis()
            if (remaining <= 0L) {
                return context.getString(R.string.countdown_widget_due_now)
            }
            val totalMinutes = remaining / 60_000L
            if (totalMinutes < 60L) {
                return context.getString(
                    R.string.countdown_widget_minutes,
                    totalMinutes,
                )
            }
            if (totalMinutes < 24L * 60L) {
                return context.getString(
                    R.string.countdown_widget_hours,
                    totalMinutes / 60L,
                    totalMinutes % 60L,
                )
            }
            return context.getString(
                R.string.countdown_widget_days,
                totalMinutes / (24L * 60L),
                (totalMinutes % (24L * 60L)) / 60L,
            )
        }
    }
}
