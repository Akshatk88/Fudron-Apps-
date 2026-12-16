package com.vendor.fudron

import android.content.Context
import android.util.Log
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.Locale

/**
 * Fetches a new order's details for the native overlay.
 *
 * The restaurant's FCM push carries only ids, and the socket copy has no
 * customer name and nests items/address as objects, so the overlay showed
 * "New order" / "Customer" with no items or address. This reads the order from
 * `GET /food/restaurant/orders/:id` with the access token the Dart side mirrors
 * into SharedPreferences (see TokenStorage).
 *
 * It never refreshes the token: the backend rotates refresh tokens and treats
 * reuse as theft, so a native refresh would log the restaurant out.
 */
object OverlayOrderDetails {

    private const val TAG = "OverlayOrderDetails"
    private const val FILE = "FlutterSharedPreferences"
    private const val KEY_TOKEN = "flutter.overlay_access_token"
    private const val KEY_BASE = "flutter.overlay_api_base"
    private const val DEFAULT_BASE = "https://fudron.com/api/v1"

    /** True when the overlay data lacks the details worth fetching. */
    fun needsDetails(data: Map<String, String>): Boolean {
        fun plain(k: String) = data[k]?.trim()?.takeIf {
            it.isNotEmpty() && !it.startsWith("{") && !it.startsWith("[")
        }
        return plain("itemsList") == null || data["customerName"].isNullOrBlank() ||
            plain("customerAddress") == null
    }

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
            conn = (URL("$base/food/restaurant/orders/$orderId").openConnection() as HttpURLConnection).apply {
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
                return null
            }
            val body = conn.inputStream.bufferedReader().use { it.readText() }
            val root = JSONObject(body)
            val dataObj = root.optJSONObject("data") ?: root
            val order = dataObj.optJSONObject("order") ?: dataObj
            flatten(order, dataObj.optJSONObject("earningBreakdown"))
        } catch (e: Exception) {
            Log.w(TAG, "Order $orderId details failed: ${e.message}")
            null
        } finally {
            try { conn?.disconnect() } catch (_: Exception) {}
        }
    }

    private fun flatten(o: JSONObject, earning: JSONObject?): Map<String, String> {
        val out = HashMap<String, String>()
        fun put(key: String, value: String?) {
            val v = value?.trim()
            if (!v.isNullOrEmpty() && v != "null") out[key] = v
        }

        put("orderDisplayId", o.optString("orderId").let { if (it.isBlank()) null else "#$it" })

        // Items: "2 x Paneer Tikka, 1 x Naan"
        val items = o.optJSONArray("items")
        if (items != null && items.length() > 0) {
            var count = 0
            val lines = ArrayList<String>()
            for (i in 0 until items.length()) {
                val it = items.optJSONObject(i) ?: continue
                val qty = it.optInt("quantity", 1).coerceAtLeast(1)
                count += qty
                val name = it.optString("name").trim()
                val variant = it.optString("variantName").trim()
                if (name.isNotEmpty()) {
                    lines += "$qty x $name" + if (variant.isNotEmpty() && variant != "null") " ($variant)" else ""
                }
            }
            put("itemCount", count.toString())
            put("itemsList", lines.joinToString("\n"))
        }

        // Amount: restaurant's net earning when the ledger has it, else
        // bill/total.
        put("restaurantEarning", num(earning, "netEarning"))
        val pricing = o.optJSONObject("pricing")
        put("total", num(o, "restaurantBill") ?: num(pricing, "restaurantBill")
            ?: num(pricing, "total") ?: num(o, "total"))

        val payment = o.optJSONObject("payment")
        put("paymentMethod", o.optString("paymentMethod").ifBlank { payment?.optString("method") ?: "" })

        val user = o.optJSONObject("userId")
        val addr = o.optJSONObject("deliveryAddress")
        put("customerName", o.optString("customerName").ifBlank {
            user?.optString("name")?.ifBlank { addr?.optString("name") ?: "" } ?: addr?.optString("name") ?: ""
        })
        put("customerAddress", addressText(addr))
        return out
    }

    private fun num(o: JSONObject?, key: String): String? {
        if (o == null || !o.has(key) || o.isNull(key)) return null
        val d = o.optDouble(key, Double.NaN)
        return if (d.isNaN() || d <= 0.0) null else String.format(Locale.US, "%.2f", d)
    }

    private fun addressText(a: JSONObject?): String {
        if (a == null) return ""
        val formatted = a.optString("formattedAddress")
        if (formatted.isNotBlank() && formatted != "null") return formatted
        return listOf("street", "address", "additionalDetails", "city", "state", "zipCode")
            .map { a.optString(it).trim() }
            .filter { it.isNotEmpty() && !it.equals("NA", true) && it != "null" }
            .distinct()
            .joinToString(", ")
    }
}
