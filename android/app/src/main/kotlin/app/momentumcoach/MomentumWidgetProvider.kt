package app.momentumcoach

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * The home screen widget: today's habits, the best streak and the quote of
 * the day. The app writes the lines, already translated (see
 * lib/services/home_widget_bridge.dart); this only picks the ones for today.
 */
class MomentumWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        // After midnight yesterday's ticks no longer count, and until the app
        // is opened nothing has been ticked today.
        val isToday = widgetData.getString("day", null) == today
        val habits =
            widgetData.getString(if (isToday) "habits_line" else "habits_line_new_day", null)
                ?: context.getString(R.string.widget_open_app)
        val streak = if (isToday) widgetData.getString("streak_line", null).orEmpty() else ""
        val quote =
            widgetData.getString("quote_$today", null)
                ?: context.getString(R.string.widget_default_quote)

        for (id in appWidgetIds) {
            val views =
                RemoteViews(context.packageName, R.layout.momentum_widget).apply {
                    setTextViewText(R.id.widget_habits, habits)
                    setTextViewText(R.id.widget_streak, streak)
                    setTextViewText(R.id.widget_quote, quote)
                    setOnClickPendingIntent(
                        R.id.widget_root,
                        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                    )
                }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
