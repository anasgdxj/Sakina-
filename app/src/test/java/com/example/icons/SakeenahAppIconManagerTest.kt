package com.example.icons

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class SakeenahAppIconManagerTest {
    private lateinit var context: Context

    private fun alias(name: String) =
        ComponentName(context.packageName, "${context.packageName}.$name")

    @Before
    fun setUp() {
        context = RuntimeEnvironment.getApplication()
    }

    @Test
    fun defaultLauncherAliasIsClassic() {
        assertEquals("classic", SakeenahAppIconManager.currentStyleId(context))
    }

    @Test
    fun selectingNightEnablesOnlyTheMatchingApplicationAlias() {
        assertTrue(SakeenahAppIconManager.applyStyle(context, "night"))

        val manager = context.packageManager
        assertEquals(
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            manager.getComponentEnabledSetting(alias("LauncherNight"))
        )
        assertEquals(
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            manager.getComponentEnabledSetting(alias("LauncherClassic"))
        )
        assertEquals(
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
            manager.getComponentEnabledSetting(alias("LauncherStar"))
        )
        assertEquals("night", SakeenahAppIconManager.currentStyleId(context))
    }

    @Test
    fun selectingClassicRestoresTheOriginalLauncherAlias() {
        SakeenahAppIconManager.applyStyle(context, "night")

        assertTrue(SakeenahAppIconManager.applyStyle(context, "classic"))
        assertEquals("classic", SakeenahAppIconManager.currentStyleId(context))
        assertEquals(
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            context.packageManager.getComponentEnabledSetting(alias("LauncherClassic"))
        )
    }

    @Test
    fun unknownStyleIsRejectedWithoutChangingTheCurrentIcon() {
        assertFalse(SakeenahAppIconManager.applyStyle(context, "unknown"))
        assertEquals("classic", SakeenahAppIconManager.currentStyleId(context))
    }
}
