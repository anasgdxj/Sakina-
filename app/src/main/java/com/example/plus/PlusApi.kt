package com.example.plus

import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

/** Result of a Plus backend call. [status] is the HTTP status, [json] the parsed body (empty object on parse failure). */
data class PlusHttpResult(val status: Int, val json: JSONObject) {
    val ok: Boolean get() = status in 200..299
    val code: String get() = json.optString("code", "")
    val message: String get() = json.optString("error", json.optString("message", "HTTP $status"))
}

/**
 * Minimal, allow-listed HTTPS client for the Sakeenah Plus backend. It never carries card data:
 * payment details are only ever entered on the provider's hosted page or in Google Play.
 */
object PlusApi {
    const val BASE_URL = "https://noor-alabad.pages.dev"
    private const val MAX_BODY = 512 * 1024

    private val GET_PATHS = setOf("/api/plans", "/api/membership/me", "/api/payments/methods")
    private val POST_PATHS = setOf(
        "/api/payments/checkout",
        "/api/payments/redeem",
        "/api/payments/play/verify",
        "/api/payments/manual-request"
    )

    fun get(path: String, idToken: String?): PlusHttpResult {
        require(path in GET_PATHS) { "Unsupported Plus endpoint." }
        return request("GET", path, idToken, null)
    }

    fun post(path: String, idToken: String?, body: JSONObject): PlusHttpResult {
        require(path in POST_PATHS) { "Unsupported Plus endpoint." }
        return request("POST", path, idToken, body.toString())
    }

    private fun request(method: String, path: String, idToken: String?, body: String?): PlusHttpResult {
        val connection = URL(BASE_URL + path).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = method
            connection.connectTimeout = 10_000
            connection.readTimeout = 15_000
            connection.setRequestProperty("Accept", "application/json")
            if (!idToken.isNullOrBlank()) connection.setRequestProperty("Authorization", "Bearer $idToken")
            if (body != null) {
                connection.doOutput = true
                connection.setRequestProperty("Content-Type", "application/json; charset=utf-8")
                connection.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }
            }
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val text = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            if (text.length > MAX_BODY) throw IOException("Response exceeded the allowed size.")
            val json = runCatching { JSONObject(text) }.getOrDefault(JSONObject())
            return PlusHttpResult(status, json)
        } finally {
            connection.disconnect()
        }
    }
}
