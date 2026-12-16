package com.delivery.fudron

import android.content.Context
import android.util.Log
import org.json.JSONObject

/**
 * Rider settings the Dart side persists with shared_preferences, read natively
 * so the background new-order overlay / notification obey them even when the
 * Flutter engine is not running.
 *
 * shared_preferences (legacy API) stores everything in the
 * "FlutterSharedPreferences" file with keys prefixed "flutter.":
 *   - flutter.rider_business_settings  JSON string (BusinessSettingsCache)
 *   - flutter.rider_can_accept_more    boolean (RiderCapacityCache)
 *   - flutter.rider_rejected_orders    JSON string { orderId: msSinceEpoch } (RejectedOffersStore)
 * Any missing or unreadable value falls back to the app's old behaviour.
 */
object RiderPrefs {

    private const val TAG = "RiderPrefs"
    private const val FILE = "FlutterSharedPreferences"
    private const val KEY_BUSINESS_SETTINGS = "flutter.rider_business_settings"
    private const val KEY_CAN_ACCEPT_MORE = "flutter.rider_can_accept_more"
    private const val KEY_REJECTED_ORDERS = "flutter.rider_rejected_orders"

    /** Same window as RejectedOffersStore.ttl on the Dart side. */
    private const val REJECTED_TTL_MS = 12L * 60 * 60 * 1000

    /** Admin's "show earning to rider" switch; true when unknown. */
    fun showEarning(context: Context): Boolean {
        return try {
            val raw = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
                .getString(KEY_BUSINESS_SETTINGS, null)
            if (raw.isNullOrBlank()) true else JSONObject(raw).optBoolean("showEarning", true)
        } catch (e: Exception) {
            Log.w(TAG, "showEarning unreadable, showing earnings: ${e.message}")
            true
        }
    }

    /**
     * Whether the rider has room for another delivery (`canAcceptMore` from
     * /orders/current, last seen by the app); true when unknown.
     */
    fun canAcceptMore(context: Context): Boolean {
        return try {
            val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
            if (!prefs.contains(KEY_CAN_ACCEPT_MORE)) true else prefs.getBoolean(KEY_CAN_ACCEPT_MORE, true)
        } catch (e: Exception) {
            Log.w(TAG, "canAcceptMore unreadable, allowing offers: ${e.message}")
            true
        }
    }

    /**
     * Whether the rider rejected any of [ids] (Mongo id or order code) in the
     * last 12 hours: saved by the app, or queued by the notification's Reject
     * action and not yet reported. The backend keeps re-offering a rejected
     * order to the same rider. False when unknown.
     */
    fun wasRejected(context: Context, vararg ids: String?): Boolean {
        val wanted = ids.mapNotNull { id ->
            id?.trim()?.removePrefix("#")?.takeIf { it.isNotEmpty() }
        }
        if (wanted.isEmpty()) return false
        return try {
            val pending = context
                .getSharedPreferences(RejectOrderReceiver.PREFS_NAME, Context.MODE_PRIVATE)
                .getStringSet(RejectOrderReceiver.KEY_PENDING_REJECTIONS, null)
                ?: emptySet()
            if (wanted.any { it in pending }) return true

            val raw = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
                .getString(KEY_REJECTED_ORDERS, null)
            if (raw.isNullOrBlank()) return false
            val saved = JSONObject(raw)
            val now = System.currentTimeMillis()
            wanted.any { id ->
                val at = if (saved.has(id)) saved.optLong(id, -1L) else -1L
                at in 0..now && now - at < REJECTED_TTL_MS
            }
        } catch (e: Exception) {
            Log.w(TAG, "rejected orders unreadable, allowing offer: ${e.message}")
            false
        }
    }
}
