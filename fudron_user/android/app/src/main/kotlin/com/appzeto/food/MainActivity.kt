package com.appzeto.food

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ensureHeadsUpChannels()
    }

    /**
     * Order pushes (confirmed, cancelled, ...) arrive with channel_id "default".
     * While the app is closed Android displays them itself, using that
     * channel's importance. If an older build let Firebase create "default" at
     * normal importance, the push only lands silently in the tray instead of
     * dropping down as a banner. Android never lets an app raise an existing
     * channel's importance, so a low channel is deleted and recreated as HIGH.
     */
    private fun ensureHeadsUpChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audio = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val channels = listOf(
            "default" to "Order updates",
            "high_importance_channel" to "High Importance Notifications",
        )
        for ((id, name) in channels) {
            val existing = manager.getNotificationChannel(id)
            if (existing != null && existing.importance >= NotificationManager.IMPORTANCE_HIGH) {
                continue
            }
            if (existing != null) manager.deleteNotificationChannel(id)
            val channel = NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Order confirmed, cancelled and delivery updates."
                enableVibration(true)
                enableLights(true)
                setSound(sound, audio)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(channel)
        }
    }
}
