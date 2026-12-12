package app.momentumcoach

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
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

        // An inexact alarm: needs no special permission, and may ring a
        // little late while the phone is dozing.
        val alarms = context.getSystemService(AlarmManager::class.java)
        alarms?.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            endsAtMillis,
            donePendingIntent(context, doneTitle, doneText),
        )
    }

    fun cancel(context: Context) {
        NotificationManagerCompat.from(context).cancel(RUNNING_ID)
        context
            .getSystemService(AlarmManager::class.java)
            ?.cancel(donePendingIntent(context, "", ""))
    }

    internal fun showDone(context: Context, title: String, text: String) {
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

    private fun donePendingIntent(context: Context, title: String, text: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, FocusDoneReceiver::class.java)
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
            intent.getStringExtra(FocusTimer.EXTRA_TITLE).orEmpty(),
            intent.getStringExtra(FocusTimer.EXTRA_TEXT).orEmpty(),
        )
    }
}
