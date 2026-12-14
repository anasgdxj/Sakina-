package com.example.data.update

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class AppUpdateCheckerTest {
    private val packageName = "com.aistudio.nooralabad.qmrkzt"
    private val validHash = "a".repeat(64)

    private fun manifest(
        versionCode: Int = 25,
        packageName: String = this.packageName,
        downloadUrl: String = "https://noor-alabad.pages.dev/downloads/app-release.apk",
        sha256: String = validHash,
        sizeBytes: Long = 1_024L,
        forceUpdate: Boolean = false,
        minimumVersionCode: Int = 1
    ): String = """
        {
          "packageName": "$packageName",
          "versionName": "2.1.0",
          "versionCode": $versionCode,
          "downloadUrl": "$downloadUrl",
          "sha256": "$sha256",
          "sizeBytes": $sizeBytes,
          "forceUpdate": $forceUpdate,
          "minimumVersionCode": $minimumVersionCode,
          "releaseNotes": "تحسينات وإصلاحات"
        }
    """.trimIndent()

    @Test
    fun acceptsNewerVersionFromTrustedHttpsEndpoint() {
        val result = AppUpdateChecker.parseManifestJson(
            jsonText = manifest(forceUpdate = true, minimumVersionCode = 24),
            currentVersionName = "2.0.0",
            currentVersionCode = 24,
            expectedPackage = packageName
        )

        assertTrue(result is UpdateCheckResult.Available)
        val available = result as UpdateCheckResult.Available
        assertEquals(25, available.versionCode)
        assertEquals("2.1.0", available.versionName)
        assertEquals("a".repeat(64), available.sha256)
        assertTrue(available.forceUpdate)
        assertEquals("https://noor-alabad.pages.dev/downloads/app-release.apk", available.downloadUrl)
    }

    @Test
    fun reportsUpToDateWhenManifestVersionIsNotNewer() {
        val result = AppUpdateChecker.parseManifestJson(
            jsonText = manifest(versionCode = 24),
            currentVersionName = "2.0.0",
            currentVersionCode = 24,
            expectedPackage = packageName
        )

        assertTrue(result is UpdateCheckResult.UpToDate)
        val upToDate = result as UpdateCheckResult.UpToDate
        assertEquals("2.0.0", upToDate.currentVersionName)
        assertEquals(24, upToDate.currentVersionCode)
    }

    @Test
    fun rejectsPackageMismatch() {
        val result = runCatching {
            AppUpdateChecker.parseManifestJson(
                jsonText = manifest(packageName = "com.example.unrelated"),
                currentVersionName = "2.0.0",
                currentVersionCode = 24,
                expectedPackage = packageName
            )
        }
        assertTrue(result.isFailure)
    }

    @Test
    fun rejectsUntrustedHostsAndNonHttpsUrls() {
        val untrustedHost = runCatching {
            AppUpdateChecker.parseManifestJson(
                jsonText = manifest(downloadUrl = "https://example.com/downloads/app-release.apk"),
                currentVersionName = "2.0.0",
                currentVersionCode = 24,
                expectedPackage = packageName
            )
        }
        val insecureScheme = runCatching {
            AppUpdateChecker.parseManifestJson(
                jsonText = manifest(downloadUrl = "http://noor-alabad.pages.dev/downloads/app-release.apk"),
                currentVersionName = "2.0.0",
                currentVersionCode = 24,
                expectedPackage = packageName
            )
        }

        assertTrue(untrustedHost.isFailure)
        assertTrue(insecureScheme.isFailure)
    }

    @Test
    fun acceptsPackagesLargerThanTheLegacyLimit() {
        val result = AppUpdateChecker.parseManifestJson(
            jsonText = manifest(sizeBytes = 26L * 1024L * 1024L),
            currentVersionName = "2.0.0",
            currentVersionCode = 24,
            expectedPackage = packageName
        )

        assertTrue(result is UpdateCheckResult.Available)
    }

    @Test
    fun rejectsInvalidChecksumAndOversizedApk() {
        val badChecksum = runCatching {
            AppUpdateChecker.parseManifestJson(
                jsonText = manifest(sha256 = "not-a-checksum"),
                currentVersionName = "2.0.0",
                currentVersionCode = 24,
                expectedPackage = packageName
            )
        }
        val oversized = runCatching {
            AppUpdateChecker.parseManifestJson(
                jsonText = manifest(sizeBytes = 65L * 1024L * 1024L),
                currentVersionName = "2.0.0",
                currentVersionCode = 24,
                expectedPackage = packageName
            )
        }

        assertFalse(badChecksum.isSuccess)
        assertFalse(oversized.isSuccess)
    }
}
