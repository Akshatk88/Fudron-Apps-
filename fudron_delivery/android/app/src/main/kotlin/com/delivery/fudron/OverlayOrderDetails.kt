package com.delivery.fudron

import android.content.Context
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL

/**
 * Fetches an offered order's details for the native overlay.
 *
 * The rider's FCM offer carries only ids, so an overlay raised from a push
 * (app in background or killed) had nothing to show except placeholders. This
 * reads the order from `GET /food/delivery/orders/:id` using the access token
 * the Dart side mirrors into SharedPreferences (see TokenStorage).
 *
 * It never refreshes the token itself: the backend rotates refresh tokens and
 * treats reuse as theft, so a native refresh would log the rider out of the
 * app. With an expired token this simply returns null.
 */
object OverlayOrderDetails {

    private const val TAG = "OverlayOrderDetails"
    private const val FILE = "FlutterSharedPreferences"
    private const val KEY_TOKEN = "flutter.overlay_access_token"
    private const val KEY_BASE = "flutter.overlay_api_base"
    private const val DEFAULT_BASE = "https://fudron.com/api/v1"

    /** True when the overlay data lacks the details worth fetching. */
    fun needsDetails(data: Map<String, String>): Boolean =
        data["restaurantName"].isNullOrBlank() || data["customerAddress"].isNullOrBlank()

    /** Blocking — call off the main thread. Flat string map, or null. */
    fun fetch(context: Context, orderId: String): Map<String, String>? {
        val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)
        val token = prefs.getString(KEY_TOKEN, null)
        if (token.isNullOrBlank()) {
            Log.w(TAG, "No access token mirrored — cannot load order $orderId")
            return null
        }
        val base = (prefs.getString(KEY_BASE, null) ?: DEFAULT_BASE).trimEnd('/')

        var conn: HttpURLConnection? = null
        return try {
            conn = (URL("$base/food/delivery/orders/$orderId").openConnection() as HttpURLConnection).apply {
                connectTimeout = 6000
                readTimeout = 6000
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Accept", "application/json")
            }
            val code = conn.responseCode
            if (code !in 200..299) {
                val err = try {
                    conn.errorStream?.bufferedReader()?.use { it.readText() }?.take(200)
                } catch (_: Exception) { null }
                Log.w(TAG, "Order $orderId details HTTP $code: $err")
                if (code == 403 || code == 404) {
                    return fetchFromAvailable(base, token, orderId)?.let { flatten(it) }
                }
                return null
            }
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val root = JSONObject(body)
            val dataObj = root.optJSONObject("data") ?: root
            val order = dataObj.optJSONObject("order") ?: dataObj
            flatten(order)
        } catch (e: Exception) {
            Log.w(TAG, "Order $orderId details failed: ${e.message}")
            null
        } finally {
            try { conn?.disconnect() } catch (_: Exception) {}
        }
    }

    /**
     * The order from `GET /food/delivery/orders/available`, which does list
     * offers to this rider, matched by Mongo `_id` or order code. Null when it
     * is not there (taken, cancelled) or the call fails.
     */
    private fun fetchFromAvailable(base: String, token: String, orderId: String): JSONObject? {
        var conn: HttpURLConnection? = null
        return try {
            conn = (URL("$base/food/delivery/orders/available?page=1&limit=100").openConnection() as HttpURLConnection).apply {
                connectTimeout = 6000
                readTimeout = 6000
                setRequestProperty("Authorization", "Bearer $token")
                setRequestProperty("Accept", "application/json")
            }
            val code = conn.responseCode
            if (code !in 200..299) {
                Log.w(TAG, "Available orders HTTP $code while looking for $orderId")
                return null
            }
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val root = JSONObject(body)
            // `data: { data: [...], meta, pagination }` (or a bare array).
            val list = root.optJSONObject("data")?.optJSONArray("data")
                ?: root.optJSONArray("data")
                ?: return null
            val found = findInList(list, orderId)
            Log.i(TAG, "Order $orderId ${if (found != null) "found" else "not found"} in available list")
            found
        } catch (e: Exception) {
            Log.w(TAG, "Available orders lookup for $orderId failed: ${e.message}")
            null
        } finally {
            try { conn?.disconnect() } catch (_: Exception) {}
        }
    }

    private fun findInList(list: JSONArray, orderId: String): JSONObject? {
        val id = orderId.trim()
        if (id.isEmpty()) return null
        val code = id.removePrefix("#")
        for (i in 0 until list.length()) {
            val o = list.optJSONObject(i) ?: continue
            for (key in listOf("_id", "orderMongoId", "orderId", "order_id")) {
                if (!o.has(key) || o.isNull(key)) continue
                val value = o.optString(key).trim()
                if (value.isNotEmpty() && (value == id || value == code)) return o
            }
        }
        return null
    }

    private fun flatten(o: JSONObject): Map<String, String> {
        val out = HashMap<String, String>()
        fun put(key: String, value: String?) {
            val v = value?.trim()
            if (!v.isNullOrEmpty() && v != "null") out[key] = v
        }

        val restaurantObj = o.optJSONObject("restaurantId")
        put("restaurantName", o.optString("restaurantName").ifBlank {
            restaurantObj?.optString("restaurantName")?.ifBlank { restaurantObj.optString("name") } ?: ""
        })

        val rLoc = o.optJSONObject("restaurantLocation") ?: restaurantObj?.optJSONObject("location")
        put("restaurantAddress", o.optString("restaurantAddress").ifBlank {
            rLoc?.optString("address")?.ifBlank { rLoc.optString("formattedAddress") } ?: ""
        })
        latLng(rLoc)?.let { (lat, lng) ->
            put("pickupLat", lat.toString()); put("pickupLng", lng.toString())
        }

        val addr = o.optJSONObject("deliveryAddress")
        put("customerName", o.optString("customerName").ifBlank {
            o.optString("userName").ifBlank { addr?.optString("name") ?: "" }
        })
        put("customerAddress", o.optString("customerAddress").ifBlank { addressText(addr) })
        val cLoc = o.optJSONObject("customerLocation") ?: addr?.optJSONObject("location")
        latLng(cLoc)?.let { (lat, lng) ->
            put("dropLat", lat.toString()); put("dropLng", lng.toString())
        }

        val pricing = o.optJSONObject("pricing")
        put("riderEarning", num(o, "riderEarning") ?: num(o, "earnings")
            ?: num(pricing, "driverEarning") ?: num(o, "deliveryFee"))
        put("tripDistanceKm", num(o, "deliveryDistanceKm") ?: num(o, "distanceKm")
            ?: num(pricing, "deliveryDistanceKm"))
        put("orderDisplayId", o.optString("orderId").let { if (it.isBlank()) null else "#$it" })
        put("offerTimeoutSec", num(o, "offerTimeoutSec"))
        return out
    }

    private fun num(o: JSONObject?, key: String): String? {
        if (o == null || !o.has(key) || o.isNull(key)) return null
        val d = o.optDouble(key, Double.NaN)
        return if (d.isNaN() || d <= 0.0) null else d.toString()
    }

    private fun latLng(loc: JSONObject?): Pair<Double, Double>? {
        if (loc == null) return null
        val lat = loc.optDouble("latitude", loc.optDouble("lat", Double.NaN))
        val lng = loc.optDouble("longitude", loc.optDouble("lng", Double.NaN))
        if (!lat.isNaN() && !lng.isNaN()) return lat to lng
        val c: JSONArray = loc.optJSONArray("coordinates") ?: return null
        if (c.length() < 2) return null
        return c.optDouble(1) to c.optDouble(0)
    }

    private fun addressText(a: JSONObject?): String {
        if (a == null) return ""
        val formatted = a.optString("formattedAddress")
        if (formatted.isNotBlank()) return formatted
        return listOf("street", "address", "additionalDetails", "city", "state", "zipCode")
            .map { a.optString(it).trim() }
            .filter { it.isNotEmpty() && !it.equals("NA", true) && it != "null" }
            .distinct()
            .joinToString(", ")
    }
}
