package app.momentumcoach

import android.annotation.SuppressLint
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** The focus timer's notifications, for lib/services/focus_notifications.dart. */
class FocusTimerChannel(private val context: Context, messenger: BinaryMessenger) :
    MethodChannel.MethodCallHandler {
    init {
        MethodChannel(messenger, "momentum/focus_timer").setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val endsAt = call.argument<Number>("endsAtMillis")?.toLong()
                if (endsAt == null) {
                    result.error("bad_args", "endsAtMillis is required", null)
                    return
                }
                FocusTimer.show(
                    context,
                    endsAt,
                    title = call.argument<String>("title").orEmpty(),
                    text = call.argument<String>("text").orEmpty(),
                    doneTitle = call.argument<String>("doneTitle").orEmpty(),
                    doneText = call.argument<String>("doneText").orEmpty(),
                )
                result.success(null)
            }
            "done" -> {
                val endsAt = call.argument<Number>("endsAtMillis")?.toLong()
                if (endsAt == null) {
                    result.error("bad_args", "endsAtMillis is required", null)
                    return
                }
                FocusTimer.done(
                    context,
                    endsAt,
                    title = call.argument<String>("doneTitle").orEmpty(),
                    text = call.argument<String>("doneText").orEmpty(),
                )
                result.success(null)
            }
            "cancel" -> {
                FocusTimer.cancel(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}

object FocusTimer {
    private const val TAG = "MomentumFocusTimer"
    private const val RUNNING_CHANNEL = "focus_timer"
    private const val DONE_CHANNEL = "focus_done"
    private const val RUNNING_ID = 4201
    internal const val DONE_ID = 4202
    internal const val EXTRA_TITLE = "title"
    internal const val EXTRA_TEXT = "text"
    internal const val EXTRA_ENDS_AT = "endsAtMillis"

    /**
     * The end time of the session last announced as complete. The alarm and
     * the app can both come to announce the same session, in either order;
     * this is what makes the second one do nothing. Both run on the main
     * thread of the one process, and a process that has been restarted has
     * no timer left to announce anything, so memory is enough.
     */
    private var announcedEndMillis = Long.MIN_VALUE

    /**
     * Shows the countdown as an ongoing notification and arranges the
     * "session complete" one for [endsAtMillis].
     *
     * On Android 16 the countdown asks to be a Live Update, which puts it on
     * the lock screen and as a chip in the status bar. Whether it is shown
     * that way is up to the system and the person's settings; on older
     * versions it is an ordinary ongoing notification.
     */
    fun show(
        context: Context,
        endsAtMillis: Long,
        title: String,
        text: String,
        doneTitle: String,
        doneText: String,
    ) {
        val remaining = endsAtMillis - System.currentTimeMillis()
        if (remaining <= 0) return
        val notifications = NotificationManagerCompat.from(context)
        // Without permission the timer simply runs inside the app.
        if (!notifications.areNotificationsEnabled()) return
        ensureChannels(context)

        val running =
            NotificationCompat.Builder(context, RUNNING_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_reminder)
                .setContentTitle(title)
                .setContentText(text)
                .setCategory(NotificationCompat.CATEGORY_STOPWATCH)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                // Counts down to the end of the session by itself.
                .setWhen(endsAtMillis)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
                // Gone at the end even if the "complete" alarm runs late.
                .setTimeoutAfter(remaining)
                .setContentIntent(openApp(context))
                .setRequestPromotedOngoing(true)
                .build()
        try {
            notifications.notify(RUNNING_ID, running)
        } catch (e: SecurityException) {
            Log.w(TAG, "Not allowed to post the timer notification", e)
            return
        }

        setDoneAlarm(
            context,
            endsAtMillis,
            donePendingIntent(context, endsAtMillis, doneTitle, doneText),
        )
    }

    /**
     * Sets the alarm that announces the end of a session when the app is not
     * awake to do it itself (see [done]).
     *
     * It rings on time where the phone allows that without the person being
     * asked for anything: always before Android 12, and from Android 12 only
     * where the system says the app may set exact alarms. The app does not
     * ask for that permission, so there it is normally an inexact alarm,
     * which Android may deliver late while the phone lies idle (within an
     * hour, by its documentation).
     */
    // Lint wants the permission in the manifest; the check below is what
    // stands in for it.
    @SuppressLint("MissingPermission")
    private fun setDoneAlarm(context: Context, endsAtMillis: Long, operation: PendingIntent) {
        val alarms = context.getSystemService(AlarmManager::class.java) ?: return
        val exactAllowed =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S || alarms.canScheduleExactAlarms()
        if (exactAllowed) {
            try {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endsAtMillis, operation)
                return
            } catch (e: SecurityException) {
                // The permission was taken away between the check and the call.
                Log.w(TAG, "Not allowed to set an exact alarm", e)
            }
        }
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, endsAtMillis, operation)
    }

    fun cancel(context: Context) {
        NotificationManagerCompat.from(context).cancel(RUNNING_ID)
        cancelDoneAlarm(context)
    }

    /**
     * The app saw the session end itself: announce it now rather than when
     * the alarm gets round to it, and call the alarm off.
     */
    fun done(context: Context, endsAtMillis: Long, title: String, text: String) {
        cancelDoneAlarm(context)
        showDone(context, endsAtMillis, title, text)
    }

    private fun cancelDoneAlarm(context: Context) {
        context
            .getSystemService(AlarmManager::class.java)
            ?.cancel(donePendingIntent(context, 0L, "", ""))
    }

    /** Announces the session that ended at [endsAtMillis], once. */
    internal fun showDone(context: Context, endsAtMillis: Long, title: String, text: String) {
        if (endsAtMillis == announcedEndMillis) return
        announcedEndMillis = endsAtMillis
        val notifications = NotificationManagerCompat.from(context)
        notifications.cancel(RUNNING_ID)
        if (!notifications.areNotificationsEnabled()) return
        ensureChannels(context)
        val done =
            NotificationCompat.Builder(context, DONE_CHANNEL)
                .setSmallIcon(R.drawable.ic_stat_reminder)
                .setContentTitle(title)
                .setContentText(text)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(openApp(context))
                .build()
        try {
            notifications.notify(DONE_ID, done)
        } catch (e: SecurityException) {
            Log.w(TAG, "Not allowed to post the completion notification", e)
        }
    }

    private fun ensureChannels(context: Context) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel(
                    RUNNING_CHANNEL,
                    context.getString(R.string.focus_channel_running),
                    // Quiet, but high enough to be eligible as a Live Update.
                    NotificationManager.IMPORTANCE_LOW,
                )
                .apply { setShowBadge(false) }
        )
        manager.createNotificationChannel(
            NotificationChannel(
                DONE_CHANNEL,
                context.getString(R.string.focus_channel_done),
                NotificationManager.IMPORTANCE_HIGH,
            )
        )
    }

    private fun openApp(context: Context): PendingIntent =
        PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /**
     * The alarm's broadcast. There is only ever one: the extras do not make
     * it a different one, so setting it again replaces it and any of them
     * cancels it.
     */
    private fun donePendingIntent(
        context: Context,
        endsAtMillis: Long,
        title: String,
        text: String,
    ): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, FocusDoneReceiver::class.java)
                .putExtra(EXTRA_ENDS_AT, endsAtMillis)
                .putExtra(EXTRA_TITLE, title)
                .putExtra(EXTRA_TEXT, text),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}

/** Fires when a focus session ends. */
class FocusDoneReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        FocusTimer.showDone(
            context,
            intent.getLongExtra(FocusTimer.EXTRA_ENDS_AT, 0L),
            intent.getStringExtra(FocusTimer.EXTRA_TITLE).orEmpty(),
            intent.getStringExtra(FocusTimer.EXTRA_TEXT).orEmpty(),
        )
    }
}
