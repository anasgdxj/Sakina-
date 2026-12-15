package com.example.data.update

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class SakeenahAppUpdateManagerTest {
    @Test
    fun selectsFirstAvailableAbiInDevicePreferenceOrder() {
        val selected = SakeenahAppUpdateManager.selectBestAbi(
            supportedAbis = listOf("arm64-v8a", "armeabi-v7a", "x86_64"),
            availableAbis = setOf("armeabi-v7a", "arm64-v8a")
        )

        assertEquals("arm64-v8a", selected)
    }

    @Test
    fun fallsBackTo32BitWhenThatIsTheOnlyCompatibleApk() {
        val selected = SakeenahAppUpdateManager.selectBestAbi(
            supportedAbis = listOf("arm64-v8a", "armeabi-v7a"),
            availableAbis = setOf("armeabi-v7a")
        )

        assertEquals("armeabi-v7a", selected)
    }

    @Test
    fun doesNotSelectUnknownOrUnavailableAbis() {
        val selected = SakeenahAppUpdateManager.selectBestAbi(
            supportedAbis = listOf("riscv64", "arm64-v8a"),
            availableAbis = setOf("riscv64", "x86_64")
        )

        assertNull(selected)
    }
    @Test
    fun allowsOnlyKnownHttpsGitHubDownloadHosts() {
        assertEquals(true, SakeenahAppUpdateManager.isTrustedGitHubDownloadHost("api.github.com"))
        assertEquals(true, SakeenahAppUpdateManager.isTrustedGitHubDownloadHost("release-assets.githubusercontent.com"))
        assertEquals(true, SakeenahAppUpdateManager.isTrustedGitHubDownloadHost("objects.githubusercontent.com"))
        assertEquals(false, SakeenahAppUpdateManager.isTrustedGitHubDownloadHost("evil.example"))
        assertEquals(false, SakeenahAppUpdateManager.isTrustedGitHubDownloadHost("github.com.evil.example"))
    }

    @Test
    fun acceptsOnlySemanticVersionReleaseTags() {
        assertEquals(true, SakeenahAppUpdateManager.isValidReleaseTag("v2.0.8"))
        assertEquals(false, SakeenahAppUpdateManager.isValidReleaseTag("latest"))
        assertEquals(false, SakeenahAppUpdateManager.isValidReleaseTag("v2.0.8/other"))
    }

    @Test
    fun acceptsOnlyExactOfficialReleaseAssetUrl() {
        assertEquals(
            true,
            SakeenahAppUpdateManager.isTrustedReleaseAssetUrl(
                "https://github.com/anasgdxj/Sakina-/releases/download/v2.0.8/app-arm64-v8a-release.apk",
                "app-arm64-v8a-release.apk",
                "v2.0.8"
            )
        )
    }

    @Test
    fun rejectsOtherHostsTagsAndPathTraversalForReleaseAssets() {
        assertEquals(
            false,
            SakeenahAppUpdateManager.isTrustedReleaseAssetUrl(
                "https://evil.example/anasgdxj/Sakina-/releases/download/v2.0.8/app-arm64-v8a-release.apk",
                "app-arm64-v8a-release.apk",
                "v2.0.8"
            )
        )
        assertEquals(
            false,
            SakeenahAppUpdateManager.isTrustedReleaseAssetUrl(
                "https://github.com/anasgdxj/Sakina-/releases/download/v2.0.7/app-arm64-v8a-release.apk",
                "app-arm64-v8a-release.apk",
                "v2.0.8"
            )
        )
        assertEquals(
            false,
            SakeenahAppUpdateManager.isTrustedReleaseAssetUrl(
                "https://github.com/anasgdxj/Sakina-/releases/download/v2.0.8/../evil.apk",
                "app-arm64-v8a-release.apk",
                "v2.0.8"
            )
        )
    }

}
