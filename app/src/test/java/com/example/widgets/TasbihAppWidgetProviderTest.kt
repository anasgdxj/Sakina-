package com.example.widgets

import android.content.Context
import android.content.Intent
import org.junit.Assert.assertEquals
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
        assertEquals(13L, actual)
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
        assertEquals(0L, actual)
    }
}
