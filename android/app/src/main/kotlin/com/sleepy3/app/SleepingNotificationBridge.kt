package com.sleepy3.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import android.widget.RemoteViews
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Posts the ongoing sleep-status notification with a native card.
 *
 * The Flutter notification plugin does not expose RemoteViews, so this small
 * bridge owns the custom layout while the plugin keeps handling permission and
 * the daily reminder. The chronometer base is converted from wall-clock time to
 * SystemClock.elapsedRealtime(), which is the time base the view needs.
 */
class SleepingNotificationBridge(private val context: Context) {
    private var channel: MethodChannel? = null
    private var dartReady = false
    private var pendingWake = false

    fun register(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, METHOD_CHANNEL).also { methodChannel ->
            methodChannel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "show" -> {
                        try {
                            show(call)
                            result.success(null)
                        } catch (error: Exception) {
                            result.error(
                                "sleeping_notification_failed",
                                error.message,
                                null,
                            )
                        }
                    }

                    "cancel" -> {
                        context.getSystemService(NotificationManager::class.java)
                            ?.cancel(NOTIFICATION_ID)
                        result.success(null)
                    }

                    "ready" -> {
                        // Dart is listening now. A Wake tapped during a cold
                        // start was kept until this point so it is not lost.
                        dartReady = true
                        if (pendingWake) {
                            pendingWake = false
                            result.success("wake")
                        } else {
                            result.success(null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        }
    }

    /**
     * Routes a tap or the Wake action back to Flutter.
     *
     * A tap on the card reopens Home. A cold-start Wake is kept until Dart
     * calls `ready`, because the method channel handler is not attached yet.
     */
    fun handleIntent(intent: Intent?) {
        if (intent == null) return

        if (intent.getBooleanExtra(EXTRA_WAKE, false)) {
            intent.removeExtra(EXTRA_WAKE)
            if (dartReady) {
                channel?.invokeMethod("wake", null)
            } else {
                pendingWake = true
            }
            return
        }

        if (intent.getBooleanExtra(EXTRA_OPEN_HOME, false) != true) return
        channel?.invokeMethod("opened", null)
        intent.removeExtra(EXTRA_OPEN_HOME)
    }

    private fun show(call: MethodCall) {
        val startedAtMillis = call.argument<Long>("startedAtMillis")
            ?: throw IllegalArgumentException("startedAtMillis is required")
        val countDown = call.argument<Boolean>("countDown") == true
        val title = call.argument<String>("title").orEmpty()
        val body = call.argument<String>("body").orEmpty()
        val ongoingLabel = call.argument<String>("ongoingLabel").orEmpty()
        val wakeActionLabel = call.argument<String>("wakeActionLabel").orEmpty()
        val channelName = call.argument<String>("channelName") ?: "Sleep status"
        val channelDescription = call.argument<String>("channelDescription").orEmpty()

        createChannel(channelName, channelDescription)

        val builder = Notification.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(title)
            .setContentText(body)
            .setShowWhen(false)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STOPWATCH)
            .setColor(context.getColor(R.color.notification_accent))
            .setContentIntent(openHomeIntent())

        if (ongoingLabel.isNotBlank()) {
            builder.setSubText(ongoingLabel)
        }

        // DecoratedCustomViewStyle keeps the standard action row, so the Wake
        // button works with both the custom card and the fallback layout.
        if (wakeActionLabel.isNotBlank()) {
            builder.addAction(
                Notification.Action.Builder(
                    R.drawable.ic_notification,
                    wakeActionLabel,
                    wakeIntent(),
                ).build(),
            )
        }

        val fontScale = context.resources.configuration.fontScale
        if (fontScale <= MAX_CUSTOM_FONT_SCALE) {
            try {
                val collapsed = RemoteViews(
                    context.packageName,
                    R.layout.notification_sleeping,
                )
                val expanded = RemoteViews(
                    context.packageName,
                    R.layout.notification_sleeping_big,
                )
                setCustomContent(collapsed, startedAtMillis, title, body, countDown)
                setCustomContent(expanded, startedAtMillis, title, body, countDown)
                builder
                    .setStyle(Notification.DecoratedCustomViewStyle())
                    .setCustomContentView(collapsed)
                    .setCustomBigContentView(expanded)
            } catch (_: Exception) {
                // The status matters more than the custom card: keep the
                // standard layout if a custom view cannot be inflated.
                useStandardBody(builder, body, startedAtMillis, countDown)
            }
        } else {
            // The custom card stops fitting its 64dp collapsed height at
            // large font scales; the system layout remains readable.
            useStandardBody(builder, body, startedAtMillis, countDown)
        }

        context.getSystemService(NotificationManager::class.java)
            ?.notify(NOTIFICATION_ID, builder.build())
    }

    private fun setCustomContent(
        views: RemoteViews,
        startedAtMillis: Long,
        title: String,
        body: String,
        countDown: Boolean,
    ) {
        views.setTextViewText(R.id.notification_sleeping_title, title)
        views.setTextViewText(R.id.notification_sleeping_body, body)
        val timeUntilStart = startedAtMillis - System.currentTimeMillis()
        val base = SystemClock.elapsedRealtime() +
            if (countDown) timeUntilStart else timeUntilStart.coerceAtMost(0L)
        views.setChronometer(
            R.id.notification_sleeping_chronometer,
            base,
            null,
            true,
        )
        views.setChronometerCountDown(R.id.notification_sleeping_chronometer, countDown)
    }

    private fun useStandardBody(
        builder: Notification.Builder,
        body: String,
        startedAtMillis: Long,
        countDown: Boolean,
    ) {
        builder.setStyle(Notification.BigTextStyle().bigText(body))
        if (countDown) {
            builder.setWhen(startedAtMillis)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
        }
    }

    private fun createChannel(name: String, description: String) {
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val notificationChannel = NotificationChannel(
            CHANNEL_ID,
            name,
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            this.description = description
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        manager.createNotificationChannel(notificationChannel)
    }

    private fun openHomeIntent(): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_OPEN_HOME
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_OPEN_HOME, true)
        }
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun wakeIntent(): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_WAKE
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_WAKE, true)
        }
        return PendingIntent.getActivity(
            context,
            WAKE_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    companion object {
        private const val METHOD_CHANNEL = "com.sleepy3.app/sleeping_notification"
        private const val EXTRA_OPEN_HOME = "com.sleepy3.app.extra.OPEN_HOME"
        private const val ACTION_OPEN_HOME = "com.sleepy3.app.action.OPEN_HOME"
        private const val EXTRA_WAKE = "com.sleepy3.app.extra.WAKE"
        private const val ACTION_WAKE = "com.sleepy3.app.action.WAKE"
        private const val WAKE_REQUEST_CODE = 1
        private const val CHANNEL_ID = "sleep_status"
        private const val NOTIFICATION_ID = 1002
        private const val MAX_CUSTOM_FONT_SCALE = 1.2f
    }
}
