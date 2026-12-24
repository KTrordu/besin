package com.voxellence.besin

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * The home screen widget: calories and protein left, and water, for today. It
 * only shows the summary the app last wrote (`lib/services/today_widget.dart`)
 * and never changes any record.
 */
class TodayWidget : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_NEW_DAY, Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_LOCALE_CHANGED -> updateAll(context)
        }
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val summary = Summary.load(context)
        for (id in ids) {
            manager.updateAppWidget(id, views(context, summary, manager.getAppWidgetOptions(id)))
        }
        if (ids.isNotEmpty()) scheduleNewDay(context)
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) {
        manager.updateAppWidget(id, views(context, Summary.load(context), options))
    }

    override fun onDisabled(context: Context) {
        context.getSystemService(AlarmManager::class.java)?.cancel(newDayIntent(context))
    }

    private fun views(context: Context, summary: Summary?, options: Bundle): RemoteViews {
        val isWide = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) >= WIDE_DP
        val views = RemoteViews(
            context.packageName,
            if (isWide) R.layout.today_widget_large else R.layout.today_widget_small,
        )
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(
                    context,
                    0,
                    launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                ),
            )
        }
        // The app has not been opened since the widget exists: only dashes.
        if (summary == null) return views

        val isOver = summary.caloriesLeft < 0
        views.setTextViewText(R.id.widget_calories, "${Math.abs(summary.caloriesLeft)}")
        views.setTextViewText(
            R.id.widget_calories_label,
            context.getString(if (isOver) R.string.widget_kcal_over else R.string.widget_kcal_left),
        )
        views.setViewVisibility(
            R.id.widget_protein_row,
            if (summary.showsProtein) View.VISIBLE else View.GONE,
        )
        val proteinLeft = maxOf(summary.proteinLeft, 0)
        views.setTextViewText(R.id.widget_protein_label, context.getString(R.string.widget_protein_left))
        views.setTextViewText(R.id.widget_protein, "$proteinLeft g")
        views.setTextViewText(
            R.id.widget_water_label,
            context.getString(R.string.widget_water_goal, summary.waterGoal),
        )
        views.setTextViewText(R.id.widget_water, "${summary.water} ml")
        if (isWide) {
            fun bar(id: Int, goal: Int, reached: Int) =
                views.setProgressBar(id, maxOf(goal, 1), reached.coerceIn(0, maxOf(goal, 1)), false)
            bar(R.id.widget_calories_bar, summary.calorieGoal, summary.calorieGoal - summary.caloriesLeft)
            bar(R.id.widget_protein_bar, summary.proteinGoal, summary.proteinGoal - summary.proteinLeft)
            bar(R.id.widget_water_bar, summary.waterGoal, summary.water)
        } else {
            // Too low for labels above the numbers. In portrait the height is
            // the "max" one; labels need more of it with a large font.
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)
            val isLow = height in 1 until (LABELS_DP * context.resources.configuration.fontScale).toInt()
            val labels = if (isLow) View.GONE else View.VISIBLE
            views.setViewVisibility(R.id.widget_protein_label, labels)
            views.setViewVisibility(R.id.widget_water_label, labels)
            if (isLow) {
                views.setTextViewText(
                    R.id.widget_protein,
                    context.getString(R.string.widget_protein_short, proteinLeft),
                )
                views.setTextViewText(
                    R.id.widget_water,
                    context.getString(R.string.widget_water_short, summary.water),
                )
            }
        }
        return views
    }

    companion object {
        private const val ACTION_NEW_DAY = "com.voxellence.besin.WIDGET_NEW_DAY"
        private const val WIDE_DP = 250
        private const val LABELS_DP = 150

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context) ?: return
            val ids = manager.getAppWidgetIds(ComponentName(context, TodayWidget::class.java))
            if (ids.isNotEmpty()) TodayWidget().onUpdate(context, manager, ids)
        }

        private fun newDayIntent(context: Context) = PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, TodayWidget::class.java).setAction(ACTION_NEW_DAY),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        /** Does not wake the phone: nobody sees the widget while it sleeps. */
        private fun scheduleNewDay(context: Context) {
            val midnight = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 1)
                set(Calendar.MILLISECOND, 0)
            }
            context.getSystemService(AlarmManager::class.java)?.setWindow(
                AlarmManager.RTC,
                midnight.timeInMillis,
                10 * 60 * 1000L, // the shortest window Android accepts
                newDayIntent(context),
            )
        }
    }

    /** What the widget shows. Kept apart from the records of the app. */
    private class Summary(
        val caloriesLeft: Int,
        val calorieGoal: Int,
        val proteinLeft: Int,
        val proteinGoal: Int,
        val showsProtein: Boolean,
        val water: Int,
        val waterGoal: Int,
    ) {
        companion object {
            /** Null when the app has not written one yet. */
            fun load(context: Context): Summary? {
                val stored = TodayWidgetChannel.preferences(context)
                val day = stored.getString("day", null) ?: return null
                val isToday = day == SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Calendar.getInstance().time)
                fun int(key: String) = stored.getInt(key, 0)
                val goals = int("defaultCalories") to int("defaultProtein")
                return Summary(
                    // The numbers of another day say nothing about today.
                    caloriesLeft = if (isToday) int("caloriesLeft") else goals.first,
                    calorieGoal = if (isToday) int("calorieGoal") else goals.first,
                    proteinLeft = if (isToday) int("proteinLeft") else goals.second,
                    proteinGoal = if (isToday) int("proteinGoal") else goals.second,
                    showsProtein = stored.getBoolean("showsProtein", true),
                    water = if (isToday) int("water") else 0,
                    waterGoal = int("waterGoal"),
                )
            }
        }
    }
}

/** Receives the summary from the app and stores it for the widget. */
class TodayWidgetChannel(
    context: Context,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val context = context.applicationContext
    private val channel = MethodChannel(messenger, "com.voxellence.besin/today_widget")

    init {
        channel.setMethodCallHandler(this)
    }

    fun dispose() = channel.setMethodCallHandler(null)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "update") return result.notImplemented()
        val editor = preferences(context).edit().clear()
        for ((key, value) in call.arguments<Map<String, Any>>().orEmpty()) {
            when (value) {
                is Int -> editor.putInt(key, value)
                is Boolean -> editor.putBoolean(key, value)
                is String -> editor.putString(key, value)
            }
        }
        editor.apply()
        TodayWidget.updateAll(context)
        result.success(null)
    }

    companion object {
        fun preferences(context: Context) =
            context.getSharedPreferences("today_widget", Context.MODE_PRIVATE)
    }
}
