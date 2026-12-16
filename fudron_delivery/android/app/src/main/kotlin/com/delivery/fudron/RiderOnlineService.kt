package com.delivery.fudron

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * Keeps the app's process alive for as long as the rider is online.
 *
 * This is the piece that separates our behaviour from Zomato/Swiggy/Uber, and it
 * fixes two things that were previously worked around rather than solved:
 *
 *  - GPS going stale. Android freezes a backgrounded process, so location updates
 *    stopped whenever the rider left the app on screen. The backend then treated
 *    them as stale and dropped them from dispatch, which meant no push, which meant
 *    nothing to wake the app to refresh the GPS — a loop the rider could not escape
 *    without reopening the app. The staleness window was widened to 45 minutes to
 *    paper over it; this addresses the cause.
 *
 *  - The overlay engine cold-starting on every order. With the process alive the
 *    Flutter engine stays warm, so the incoming-order UI has far less to do before
 *    it can paint.
 *
 * A foreground service is the ONLY supported way to ask Android not to reap a
 * process. The permanent notification is not decoration — it is the price Android
 * charges, and the contract that makes the guarantee hold.
 */
class RiderOnlineService : Service() {

    companion object {
        const val ACTION_START = "com.delivery.fudron.RIDER_ONLINE_START"
        const val ACTION_STOP = "com.delivery.fudron.RIDER_ONLINE_STOP"

        private const val CHANNEL_ID = "rider_online_channel"
        private const val NOTIFICATION_ID = 4711

        fun start(context: Context) {
            val intent = Intent(context, RiderOnlineService::class.java).setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.startService(
                Intent(context, RiderOnlineService::class.java).setAction(ACTION_STOP)
            )
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        // Never let this crash the app.
        return try {
            startForegroundCompat()

            START_STICKY
        } catch (e: Exception) {
            stopSelf()
            // NOT sticky: a restart would hit the same missing permission and
            // throw again, turning one crash into a loop.
            START_NOT_STICKY
        }
    }

    private fun startForegroundCompat() {
        createChannel()

        val launch = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        }
        val contentIntent = PendingIntent.getActivity(
            this,
            0,
            launch ?: Intent(),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("You're online")
            .setContentText("Ready to receive new orders")
            .setSmallIcon(R.drawable.ic_stat_fudron)
            .setColor(0xFFCD1818.toInt())
            .setContentIntent(contentIntent)
            .setOngoing(true)
            // Silent and rankable-low: this is a persistent status, not an
            // alert.
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setShowWhen(false)
            .build()

        // Android 10 wants the type; Android 14 rejects the call without it.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            "Online status",
            NotificationManager.IMPORTANCE_LOW,
        ).apply {
            description = "Shown while you are online and available for orders"
            setShowBadge(false)
            enableVibration(false)
            setSound(null, null)
        }
        manager.createNotificationChannel(channel)
    }
}
