package com.example.widgets

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class HomeFeatureWidgetsTest {
    private lateinit var context: Context
    private lateinit var receiver: AdhkarWidgetActionReceiver

    @Before
    fun setUp() {
        context = RuntimeEnvironment.getApplication()
        receiver = AdhkarWidgetActionReceiver()
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().clear().commit()
    }

    @Test
    fun adhkarWidgetNextActionAdvancesTheSharedRotationIndex() {
        receiver.onReceive(
            context,
            Intent(context, AdhkarWidgetActionReceiver::class.java)
                .setAction(AdhkarWidgetActionReceiver.ACTION_NEXT)
        )

        assertEquals(
            1,
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getInt("sakeenah_widget_dhikr_index", 0)
        )
    }

    @Test
    fun adhkarWidgetNextActionWrapsAtTheEndOfTheCuratedRotation() {
        val catalogueSize = AdhkarHomeWidgetProvider.entryCount(context)
        assertTrue(catalogueSize >= 4)
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().putInt("sakeenah_widget_dhikr_index", catalogueSize - 1).commit()

        receiver.onReceive(
            context,
            Intent(context, AdhkarWidgetActionReceiver::class.java)
                .setAction(AdhkarWidgetActionReceiver.ACTION_NEXT)
        )

        assertEquals(
            0,
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getInt("sakeenah_widget_dhikr_index", -1)
        )
    }

    @Test
    fun unknownWidgetActionDoesNotChangeTheAdhkarRotation() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit().putInt("sakeenah_widget_dhikr_index", 2).commit()

        receiver.onReceive(context, Intent(context, AdhkarWidgetActionReceiver::class.java).setAction("untrusted"))

        assertEquals(
            2,
            context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getInt("sakeenah_widget_dhikr_index", -1)
        )
    }

    @Test
    fun adhkarActionReceiverIsNotExported() {
        val info = context.packageManager.getReceiverInfo(
            ComponentName(context, AdhkarWidgetActionReceiver::class.java),
            PackageManager.GET_META_DATA
        )
        assertFalse(info.exported)
    }

    @Test
    fun quranAndAdhkarWidgetsAreRegisteredWithAndroidLauncher() {
        val manager = context.packageManager
        val quran = manager.getReceiverInfo(
            ComponentName(context, QuranHomeWidgetProvider::class.java),
            PackageManager.GET_META_DATA
        )
        val adhkar = manager.getReceiverInfo(
            ComponentName(context, AdhkarHomeWidgetProvider::class.java),
            PackageManager.GET_META_DATA
        )

        assertTrueWidgetRegistration(quran)
        assertTrueWidgetRegistration(adhkar)
    }

    private fun assertTrueWidgetRegistration(info: android.content.pm.ActivityInfo) {
        assertNotNull(info.metaData)
        assertTrue(info.metaData?.containsKey("android.appwidget.provider") == true)
    }
}
