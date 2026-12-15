package com.example.data.update

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.security.MessageDigest

/**
 * ABI-aware updater for the single Sakeenah Android package.
 *
 * The public GitHub release carries app-update.json and one signed APK per ABI.
 * APKs are downloaded to the app-private cache and SHA-256 checked before Android
 * is asked to install them. Android still verifies the package signing identity.
 */
class SakeenahAppUpdateManager(private val context: Context) {
    private data class UpdateAsset(
        val versionName: String,
        val versionCode: Int,
        val releaseNotes: String,
        val abi: String,
        val downloadUrl: String,
        val sha256: String,
        val sizeBytes: Long
    )

    private var pendingUpdate: UpdateAsset? = null
    private var downloadedApk: File? = null

    suspend fun checkForUpdate(): Map<String, Any> = withContext(Dispatchers.IO) {
        try {
            val currentCode = currentVersionCode()
            val currentName = currentVersionName()
            val release = JSONObject(
                readText(RELEASES_LATEST_URL, "application/vnd.github+json", MAX_JSON_BYTES)
            )
            val releaseTag = release.optString("tag_name")
            require(isValidReleaseTag(releaseTag)) { "Invalid official release tag." }
            val assets = release.optJSONArray("assets")
                ?: throw IOException("GitHub release has no assets list.")
            var manifestUrl: String? = null
            for (index in 0 until assets.length()) {
                val asset = assets.optJSONObject(index) ?: continue
                if (asset.optString("name") == MANIFEST_ASSET_NAME) {
                    manifestUrl = asset.optString("browser_download_url")
                    break
                }
            }
            val trustedManifestUrl = manifestUrl
                ?: throw IOException("The latest release does not contain the update manifest.")
            validateReleaseAssetUrl(trustedManifestUrl, MANIFEST_ASSET_NAME, releaseTag)

            val manifest = JSONObject(readText(trustedManifestUrl, "application/json", MAX_JSON_BYTES))
            val manifestTag = manifest.optString("releaseTag")
            require(manifestTag == releaseTag) { "Release tag and update manifest do not match." }
            val packageName = manifest.optString("packageName")
            require(packageName == context.packageName) { "Package identity mismatch." }

            val versionName = manifest.optString("versionName").take(32)
            val versionCode = manifest.optInt("versionCode", 0)
            require(versionName.isNotBlank() && versionCode > 0) { "Invalid release version." }

            if (versionCode <= currentCode) {
                pendingUpdate = null
                downloadedApk = null
                return@withContext mapOf(
                    "status" to "up_to_date",
                    "currentVersionName" to currentName,
                    "currentVersionCode" to currentCode,
                    "latestVersionName" to versionName,
                    "latestVersionCode" to versionCode
                )
            }

            val apkEntries = manifest.optJSONArray("apks")
                ?: throw IOException("The update manifest has no ABI APK list.")
            val available = LinkedHashMap<String, JSONObject>()
            for (index in 0 until apkEntries.length()) {
                val item = apkEntries.optJSONObject(index) ?: continue
                val abi = item.optString("abi")
                if (abi in SUPPORTED_ABIS) available[abi] = item
            }
            val selectedAbi = selectBestAbi(Build.SUPPORTED_ABIS.toList(), available.keys)
                ?: return@withContext mapOf(
                    "status" to "unsupported_abi",
                    "currentVersionName" to currentName,
                    "currentVersionCode" to currentCode,
                    "latestVersionName" to versionName,
                    "latestVersionCode" to versionCode
                )

            val selected = available.getValue(selectedAbi)
            val fileName = selected.optString("fileName")
            require(fileName == "app-$selectedAbi-release.apk") { "Unexpected APK file name." }
            val downloadUrl = selected.optString("downloadUrl")
            validateReleaseAssetUrl(downloadUrl, fileName, releaseTag)
            val sha256 = selected.optString("sha256").lowercase()
            require(sha256.matches(Regex("^[a-f0-9]{64}$"))) { "Invalid APK checksum." }
            val sizeBytes = selected.optLong("sizeBytes", 0L)
            require(sizeBytes in 1L..MAX_APK_BYTES) { "Invalid APK size." }

            pendingUpdate = UpdateAsset(
                versionName = versionName,
                versionCode = versionCode,
                releaseNotes = manifest.optString("releaseNotes").take(1_500),
                abi = selectedAbi,
                downloadUrl = downloadUrl,
                sha256 = sha256,
                sizeBytes = sizeBytes
            )
            downloadedApk = null

            mapOf(
                "status" to "available",
                "currentVersionName" to currentName,
                "currentVersionCode" to currentCode,
                "versionName" to versionName,
                "versionCode" to versionCode,
                "releaseNotes" to pendingUpdate!!.releaseNotes,
                "abi" to selectedAbi,
                "sizeBytes" to sizeBytes
            )
        } catch (error: Exception) {
            pendingUpdate = null
            downloadedApk = null
            mapOf(
                "status" to "failed",
                "message" to (error.message ?: "تعذر التحقق من وجود تحديث.")
            )
        }
    }

    suspend fun downloadAndVerify(): Map<String, Any> = withContext(Dispatchers.IO) {
        val update = pendingUpdate
            ?: return@withContext mapOf("status" to "check_required")
        try {
            val folder = File(context.cacheDir, UPDATES_DIRECTORY)
            if (!folder.exists() && !folder.mkdirs()) {
                throw IOException("Unable to create the private update cache.")
            }
            val file = File(folder, "sakeenah-${update.versionCode}-${update.abi}.apk")
            if (file.isFile && file.length() == update.sizeBytes &&
                sha256(file).equals(update.sha256, ignoreCase = true)
            ) {
                downloadedApk = file
                return@withContext mapOf(
                    "status" to "downloaded",
                    "versionName" to update.versionName,
                    "versionCode" to update.versionCode,
                    "sizeBytes" to update.sizeBytes
                )
            }
            file.delete()
            val partial = File(folder, file.name + ".part")
            partial.delete()
            var connection: HttpURLConnection? = null
            try {
                connection = (URL(update.downloadUrl).openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 15_000
                    readTimeout = 45_000
                    useCaches = false
                    instanceFollowRedirects = true
                    setRequestProperty("Accept", "application/vnd.android.package-archive")
                    setRequestProperty("Accept-Encoding", "identity")
                    setRequestProperty("User-Agent", "Sakeenah-Android-Updater")
                }
                if (connection.responseCode != HttpURLConnection.HTTP_OK) {
                    throw IOException("APK download returned HTTP ${connection.responseCode}.")
                }
                if (connection.url.protocol != "https" ||
                    !isTrustedGitHubDownloadHost(connection.url.host)
                ) {
                    throw SecurityException("APK download redirected to an untrusted host.")
                }
                val contentLength = connection.contentLengthLong
                if (contentLength > 0L && contentLength != update.sizeBytes) {
                    throw IOException("Downloaded APK size does not match the release manifest.")
                }

                val digest = MessageDigest.getInstance("SHA-256")
                var total = 0L
                BufferedInputStream(connection.inputStream).use { input ->
                    BufferedOutputStream(FileOutputStream(partial)).use { output ->
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            val count = input.read(buffer)
                            if (count < 0) break
                            total += count
                            if (total > update.sizeBytes || total > MAX_APK_BYTES) {
                                throw IOException("APK is larger than the verified release size.")
                            }
                            digest.update(buffer, 0, count)
                            output.write(buffer, 0, count)
                        }
                        output.flush()
                    }
                }
                if (total != update.sizeBytes) {
                    throw IOException("APK download is incomplete.")
                }
                val actualHash = digest.digest().joinToString("") { "%02x".format(it.toInt() and 0xff) }
                if (!actualHash.equals(update.sha256, ignoreCase = true)) {
                    throw SecurityException("APK SHA-256 verification failed.")
                }
                if (!partial.renameTo(file)) throw IOException("Unable to finalize verified APK.")
                downloadedApk = file
                mapOf(
                    "status" to "downloaded",
                    "versionName" to update.versionName,
                    "versionCode" to update.versionCode,
                    "sizeBytes" to update.sizeBytes
                )
            } finally {
                connection?.disconnect()
                if (partial.exists()) partial.delete()
            }
        } catch (error: Exception) {
            downloadedApk = null
            mapOf("status" to "failed", "message" to (error.message ?: "تعذر تنزيل التحديث والتحقق منه."))
        }
    }

    fun installVerifiedApk(): String {
        val update = pendingUpdate ?: return "check_required"
        val apk = downloadedApk ?: return "download_required"
        if (!apk.isFile || apk.length() != update.sizeBytes ||
            !sha256(apk).equals(update.sha256, ignoreCase = true)
        ) {
            downloadedApk = null
            return "verification_failed"
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            !context.packageManager.canRequestPackageInstalls()
        ) {
            val settingsIntent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}")
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            context.startActivity(settingsIntent)
            return "permission_required"
        }

        val uri = FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            apk
        )
        val installIntent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(installIntent)
        return "installer_opened"
    }

    private fun currentVersionCode(): Int {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            info.versionCode
        }
    }

    private fun currentVersionName(): String =
        context.packageManager.getPackageInfo(context.packageName, 0).versionName.orEmpty()

    private fun readText(url: String, accept: String, maxBytes: Int): String {
        var connection: HttpURLConnection? = null
        try {
            connection = (URL(url).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 12_000
                readTimeout = 18_000
                useCaches = false
                instanceFollowRedirects = true
                setRequestProperty("Accept", accept)
                setRequestProperty("User-Agent", "Sakeenah-Android-Updater")
                setRequestProperty("Cache-Control", "no-cache")
            }
            if (connection.responseCode !in 200..299) {
                throw IOException("Update server returned HTTP ${connection.responseCode}.")
            }
            if (connection.url.protocol != "https" ||
                !isTrustedGitHubDownloadHost(connection.url.host)
            ) {
                throw SecurityException("Update metadata redirected to an untrusted host.")
            }
            val output = java.io.ByteArrayOutputStream()
            connection.inputStream.use { input ->
                val buffer = ByteArray(8 * 1024)
                var total = 0
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    total += count
                    if (total > maxBytes) throw IOException("Update metadata is too large.")
                    output.write(buffer, 0, count)
                }
            }
            return output.toString(Charsets.UTF_8.name())
        } finally {
            connection?.disconnect()
        }
    }

    private fun validateReleaseAssetUrl(url: String, fileName: String, releaseTag: String) {
        require(isTrustedReleaseAssetUrl(url, fileName, releaseTag)) {
            "Update asset URL does not belong to the exact official Sakeenah release."
        }
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }

    companion object {
        private const val RELEASES_LATEST_URL =
            "https://api.github.com/repos/anasgdxj/Sakina-/releases/latest"
        private const val MANIFEST_ASSET_NAME = "sakeenah-update.json"
        private const val UPDATES_DIRECTORY = "updates"
        private const val MAX_JSON_BYTES = 512 * 1024
        private const val MAX_APK_BYTES = 45L * 1024L * 1024L
        private val SUPPORTED_ABIS = setOf("arm64-v8a", "armeabi-v7a", "x86_64")

        internal fun isTrustedGitHubDownloadHost(host: String): Boolean =
            host.lowercase() in setOf(
                "github.com",
                "api.github.com",
                "objects.githubusercontent.com",
                "release-assets.githubusercontent.com",
                "github-releases.githubusercontent.com"
            )

        internal fun isValidReleaseTag(tag: String): Boolean =
            tag.matches(Regex("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))

        internal fun isTrustedReleaseAssetUrl(url: String, fileName: String, releaseTag: String): Boolean {
            if (!isValidReleaseTag(releaseTag)) return false
            return runCatching {
                val uri = URI(url)
                uri.scheme == "https" &&
                    uri.host == "github.com" &&
                    uri.userInfo == null &&
                    uri.port == -1 &&
                    uri.rawQuery == null &&
                    uri.rawFragment == null &&
                    uri.path == "/anasgdxj/Sakina-/releases/download/$releaseTag/$fileName"
            }.getOrDefault(false)
        }

        internal fun selectBestAbi(supportedAbis: List<String>, availableAbis: Set<String>): String? =
            supportedAbis.firstOrNull { it in SUPPORTED_ABIS && it in availableAbis }
    }
}
