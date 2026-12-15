package com.example.widgets

import android.content.ComponentName
import android.content.Context
import android.content.Intent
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
class TasbihAppWidgetProviderTest {

    private lateinit var context: Context
    private lateinit var receiver: TasbihWidgetActionReceiver

    @Before
    fun setUp() {
        context = RuntimeEnvironment.getApplication()
        receiver = TasbihWidgetActionReceiver()
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()
    }

    @Test
    fun homeScreenIncrementUpdatesTheFlutterSharedCounter() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .putInt("flutter.tasbih_count", 12)
            .commit()

        receiver.onReceive(
            context,
            Intent(context, TasbihWidgetActionReceiver::class.java)
                .setAction(TasbihAppWidgetProvider.ACTION_INCREMENT)
        )

        val actual = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        ).getInt("flutter.tasbih_count", 0)
        assertEquals(13, actual)
    }

    @Test
    fun homeScreenResetClearsTheFlutterSharedCounter() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .putInt("flutter.tasbih_count", 88)
            .commit()

        receiver.onReceive(
            context,
            Intent(context, TasbihWidgetActionReceiver::class.java)
                .setAction(TasbihAppWidgetProvider.ACTION_RESET)
        )

        val actual = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        ).getInt("flutter.tasbih_count", -1)
        assertEquals(0, actual)
    }
    @Test
    fun widgetActionReceiverIsPrivateWhileAppWidgetProviderIsSystemVisible() {
        val actionReceiver = context.packageManager.getReceiverInfo(
            ComponentName(context, TasbihWidgetActionReceiver::class.java),
            PackageManager.GET_META_DATA
        )
        val widgetProvider = context.packageManager.getReceiverInfo(
            ComponentName(context, TasbihAppWidgetProvider::class.java),
            PackageManager.GET_META_DATA
        )

        assertFalse(actionReceiver.exported)
        assertTrue(widgetProvider.exported)
    }

    @Test
    fun homeScreenIncrementNeverOverflowsTheSupportedCounterRange() {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .edit()
            .putInt("flutter.tasbih_count", 1_000_000_000)
            .commit()

        receiver.onReceive(
            context,
            Intent(context, TasbihWidgetActionReceiver::class.java)
                .setAction(TasbihAppWidgetProvider.ACTION_INCREMENT)
        )

        val actual = context.getSharedPreferences(
            "FlutterSharedPreferences",
            Context.MODE_PRIVATE
        ).getInt("flutter.tasbih_count", -1)
        assertEquals(1_000_000_000, actual)
    }

}
