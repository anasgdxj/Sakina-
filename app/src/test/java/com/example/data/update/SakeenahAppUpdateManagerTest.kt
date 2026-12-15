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
}
