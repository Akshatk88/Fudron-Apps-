package com.vendor.fudron

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationManagerCompat
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val ORDER_ACTION_CHANNEL = "app.foodrestaurant/new_order_action"
    private val TAG = "MainActivity"
    private val ALERT_PERMISSIONS_CHANNEL = "app.foodrestaurant/alert_permissions"

    /**
     * Held so a decision arriving from the notification can be pushed at Dart
     * immediately, instead of waiting for the next time Dart happens to poll.
     */
    private var actionChannel: MethodChannel? = null

    override fun onResume() {
        super.onResume()
        AppForeground.isForeground = true
        Log.d(TAG, "AppForeground.isForeground = true")
        if (PendingOrderAction.hasPending()) {
            actionChannel?.invokeMethod("onOrderAction", PendingOrderAction.consume())
        }
    }

    override fun onPause() {
        AppForeground.isForeground = false
        Log.d(TAG, "AppForeground.isForeground = false")
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // What the new-order ring + overlay need.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALERT_PERMISSIONS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(alertPermissionStatus())
                    "open" -> result.success(openAlertSetting(call.argument<String>("which")))
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ORDER_ACTION_CHANNEL)
            .also { channel ->
                actionChannel = channel

                PendingOrderAction.listener = { action ->
                    runOnUiThread { actionChannel?.invokeMethod("onOrderAction", action) }
                }

                channel.setMethodCallHandler { call, result ->
                    when (call.method) {
                        // Read-and-clear.
                        "consumePendingAction" -> result.success(PendingOrderAction.consume())
                        "hasPendingAction" -> result.success(PendingOrderAction.hasPending())
                        "dismissOrderAlert" -> {
                            NewOrderNotifier.dismiss(
                                applicationContext,
                                call.argument<String>("orderId"),
                            )
                            result.success(true)
                        }
                        // Used when the order is answered inside the app, so
                        // the alert and its ringing stop there too.
                        "stopAlertSound" -> {
                            NewOrderRingtone.stop(null)
                            result.success(true)
                        }
                        "startAlertSound" -> {
                            val orderId = call.argument<String>("orderId") ?: "new_order"
                            val ringMillis = (call.argument<Number>("ringMillis")?.toLong()) ?: 60000L
                            NewOrderRingtone.start(applicationContext, orderId, ringMillis)
                            result.success(true)
                        }
                        "showOrderAlert" -> {
                            val data = call.argument<Map<String, Any>>("data")
                            if (data != null) {
                                val stringMap = data.mapValues { it.value.toString() }
                                NewOrderNotifier.show(applicationContext, stringMap)
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        }
                        else -> result.notImplemented()
                    }
                }
            }
    }

    /**
     * A decision taken on the notification while the app was already running. onCreate
     * has come and gone, so Dart would not otherwise learn about it until its next
     * poll — push it now so Accept feels immediate.
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (PendingOrderAction.hasPending()) {
            actionChannel?.invokeMethod("onOrderAction", PendingOrderAction.consume())
        }
    }

    private fun alertPermissionStatus(): Map<String, Boolean> {
        val overlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
        val notifications = NotificationManagerCompat.from(this).areNotificationsEnabled()
        val fullScreen = if (Build.VERSION.SDK_INT >= 34) {
            (getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager)
                .canUseFullScreenIntent()
        } else true
        val battery = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            (getSystemService(Context.POWER_SERVICE) as PowerManager)
                .isIgnoringBatteryOptimizations(packageName)
        } else true
        return mapOf(
            "notifications" to notifications,
            "overlay" to overlay,
            "fullScreen" to fullScreen,
            "battery" to battery,
        )
    }

    private fun openAlertSetting(which: String?): Boolean {
        val pkg = Uri.parse("package:$packageName")
        val intent = when (which) {
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkg)
            "fullScreen" -> if (Build.VERSION.SDK_INT >= 34) {
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkg)
            } else null
            "battery" -> Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, pkg)
            "notifications" -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            else -> null
        } ?: return false
        return try {
            startActivity(intent)
            true
        } catch (t: Throwable) {
            // Some OEMs hide a screen: fall back to the app's info page.
            try {
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
                true
            } catch (_: Throwable) {
                false
            }
        }
    }

    /** The engine is going away; a stale listener would invoke a dead channel. */
    override fun onDestroy() {
        PendingOrderAction.listener = null
        actionChannel = null
        super.onDestroy()
    }
}
