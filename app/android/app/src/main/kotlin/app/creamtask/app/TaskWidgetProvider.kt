package app.creamtask.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import org.json.JSONArray
import java.util.Calendar
import java.util.Locale

/**
 * Read-only "today" widget. Flutter writes a small JSON snapshot to
 * SharedPreferences; this provider only filters and renders it, so it never
 * touches the Drift database while the engine is stopped.
 */
class TaskWidgetProvider : AppWidgetProvider() {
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
        private const val MAX_ROWS = 5
        private const val REQUEST_OPEN = 10
        private const val REQUEST_ADD = 11
        private const val PREFS_NAME = "FlutterSharedPreferences"
        private const val PREFS_KEY = "flutter.creamtask.widget_tasks"

        /** Called by the Flutter method channel after a task write. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TaskWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            for (id in ids) {
                manager.updateAppWidget(id, buildViews(context))
            }
        }

        private fun buildViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.creamtask_widget)
            views.removeAllViews(R.id.widget_tasks)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(
                    context,
                    REQUEST_OPEN,
                    openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )

            val addIntent = Intent(context, MainActivity::class.java).apply {
                action = MainActivity.ACTION_WIDGET_ADD
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            views.setOnClickPendingIntent(
                R.id.widget_add,
                PendingIntent.getActivity(
                    context,
                    REQUEST_ADD,
                    addIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )

            val today = todayTasks(context)
            views.setViewVisibility(
                R.id.widget_empty,
                if (today.isEmpty()) View.VISIBLE else View.GONE,
            )

            for (task in today.take(MAX_ROWS)) {
                val row = RemoteViews(
                    context.packageName,
                    R.layout.creamtask_widget_task,
                )
                row.setTextViewText(R.id.widget_task_title, task.title)
                row.setTextViewText(R.id.widget_task_time, task.timeLabel)
                row.setImageViewResource(
                    R.id.widget_task_status,
                    if (task.done) {
                        R.drawable.ic_widget_task_done
                    } else {
                        R.drawable.ic_widget_task_open
                    },
                )
                if (task.done) {
                    row.setTextColor(
                        R.id.widget_task_title,
                        ContextCompat.getColor(
                            context,
                            R.color.widget_on_surface_variant,
                        ),
                    )
                }
                views.addView(R.id.widget_tasks, row)
            }

            val remaining = today.size - MAX_ROWS
            if (remaining > 0) {
                val more = RemoteViews(
                    context.packageName,
                    R.layout.creamtask_widget_more,
                )
                more.setTextViewText(
                    R.id.widget_more,
                    context.getString(R.string.widget_more, remaining),
                )
                views.addView(R.id.widget_tasks, more)
            }

            return views
        }

        private data class WidgetTask(
            val title: String,
            val dueMillis: Long,
            val done: Boolean,
        ) {
            val timeLabel: String
                get() {
                    val calendar = Calendar.getInstance().apply {
                        timeInMillis = dueMillis
                    }
                    return String.format(
                        Locale.getDefault(),
                        "%02d:%02d",
                        calendar.get(Calendar.HOUR_OF_DAY),
                        calendar.get(Calendar.MINUTE),
                    )
                }
        }

        private fun todayTasks(context: Context): List<WidgetTask> {
            val prefs = context.getSharedPreferences(
                PREFS_NAME,
                Context.MODE_PRIVATE,
            )
            val raw = prefs.getString(PREFS_KEY, null) ?: return emptyList()
            val tasks = mutableListOf<WidgetTask>()
            try {
                val array = JSONArray(raw)
                for (index in 0 until array.length()) {
                    val item = array.optJSONObject(index) ?: continue
                    val due = item.optLong("due", 0L)
                    if (!isToday(due)) continue
                    val title = item.optString("title", "").trim()
                    if (title.isEmpty()) continue
                    tasks.add(
                        WidgetTask(
                            title = title,
                            dueMillis = due,
                            done = item.optBoolean("done", false),
                        ),
                    )
                }
            } catch (_: Exception) {
                return emptyList()
            }
            return tasks.sortedWith(
                compareBy<WidgetTask>({ it.done }, { it.dueMillis }),
            )
        }

        private fun isToday(millis: Long): Boolean {
            if (millis <= 0L) return false
            val now = Calendar.getInstance()
            val target = Calendar.getInstance().apply { timeInMillis = millis }
            return now.get(Calendar.YEAR) == target.get(Calendar.YEAR) &&
                now.get(Calendar.DAY_OF_YEAR) == target.get(Calendar.DAY_OF_YEAR)
        }
    }
}
